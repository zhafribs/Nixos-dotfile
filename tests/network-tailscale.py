#!/usr/bin/env python3
import os
import re
import shlex
import subprocess
import tempfile
import textwrap
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
NETWORK = ROOT / "modules/system/network.nix"
WATCHDOG = ROOT / "scripts/system/tailscale-watchdog.sh"


def executable(path, text):
    path.write_text(text)
    path.chmod(0o755)


def render_script(source_root, key_file, params):
    text = NETWORK.read_text()
    start = text.index("          getState()")
    end = text.index("        ''\n      );", start)
    script = text[start:end]
    optional = re.search(
        r"\$\{lib\.optionalString \(params != \"\"\) ''\n(?P<body>.*?)\n\s*''\}",
        script,
        re.S,
    )
    if not optional:
        raise AssertionError("Tailscale optional parameter block not found")
    script = (
        script[: optional.start()]
        + (optional.group("body") if params else "")
        + script[optional.end() :]
    )
    script = script.replace("''${", "${")
    script = script.replace(
        "${lib.escapeShellArg cfg.authKeyFile}", shlex.quote(str(key_file))
    )
    script = script.replace("${lib.escapeShellArgs cfg.extraUpFlags}", "--ssh")
    script = script.replace("${params}", params)
    path = source_root / "autoconnect.sh"
    path.write_text(script)
    return path


class TailscaleRegressionTests(unittest.TestCase):
    def make_mocks(self, root, fail_once=False):
        mocks = root / "bin"
        mocks.mkdir()
        executable(mocks / "jq", "#!/bin/sh\ncat\n")
        executable(mocks / "sleep", "#!/bin/sh\nexit 0\n")
        executable(
            mocks / "systemd-notify",
            "#!/bin/sh\nprintf ready >\"$MOCK_NOTIFY\"\n",
        )
        executable(
            mocks / "tailscale",
            textwrap.dedent(
                """\
                #!/bin/sh
                if [ "$1" = status ]; then
                  cat "$MOCK_STATE"
                  exit 0
                fi
                if [ "$1" = up ]; then
                  if [ "$MOCK_FAIL_ONCE" = 1 ] && [ ! -e "$MOCK_FAIL_MARKER" ]; then
                    touch "$MOCK_FAIL_MARKER"
                    exit 1
                  fi
                  printf '%s\\n' "$@" >"$MOCK_ARGS"
                  auth=""
                  while [ "$#" -gt 0 ]; do
                    if [ "$1" = --auth-key ]; then
                      auth=$2
                      shift 2
                      continue
                    fi
                    shift
                  done
                  path=${auth#file:}
                  [ -f "$path" ] || exit 1
                  cp "$path" "$MOCK_KEY_CAPTURE"
                  stat -c %a "$path" >"$MOCK_MODE_CAPTURE"
                  printf '%s' "$path" >"$MOCK_AUTH_PATH_CAPTURE"
                  printf Running >"$MOCK_STATE"
                  exit 0
                fi
                exit 1
                """
            ),
        )

    def run_script(self, root, params, initial_state, fail_once=False):
        self.make_mocks(root, fail_once=fail_once)
        key = root / "tailscale_authkey"
        key.write_text("fake-tailscale-key")
        key.chmod(0o600)
        state = root / "state"
        state.write_text(initial_state)
        script = render_script(root, key, params)
        env = os.environ.copy()
        env.update(
            {
                "PATH": str(root / "bin") + os.pathsep + env["PATH"],
                "TMPDIR": str(root),
                "MOCK_STATE": str(state),
                "MOCK_ARGS": str(root / "args"),
                "MOCK_NOTIFY": str(root / "notify"),
                "MOCK_KEY_CAPTURE": str(root / "captured-key"),
                "MOCK_MODE_CAPTURE": str(root / "captured-mode"),
                "MOCK_AUTH_PATH_CAPTURE": str(root / "captured-auth-path"),
                "MOCK_FAIL_ONCE": "1" if fail_once else "0",
                "MOCK_FAIL_MARKER": str(root / "failed-once"),
            }
        )
        return subprocess.run(
            ["bash", "-euo", "pipefail", str(script)],
            env=env,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=False,
        )

    def test_file_key_never_enters_argv(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            result = self.run_script(root, "", "NeedsLogin")
            self.assertEqual(result.returncode, 0, result.stderr)
            args = (root / "args").read_text()
            self.assertIn(f"file:{root / 'tailscale_authkey'}", args)
            self.assertIn("--ssh", args)
            self.assertNotIn("fake-tailscale-key", args)
            self.assertEqual((root / "captured-key").read_text(), "fake-tailscale-key")
            self.assertEqual((root / "captured-mode").read_text().strip(), "600")

    def test_parameterized_key_uses_private_temp_and_cleans_up(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            params = "?preauthorized=true&ephemeral=false"
            result = self.run_script(root, params, "NeedsLogin")
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(
                (root / "captured-key").read_text(), "fake-tailscale-key" + params
            )
            self.assertEqual((root / "captured-mode").read_text().strip(), "600")
            auth_path = Path((root / "captured-auth-path").read_text())
            self.assertNotEqual(auth_path, root / "tailscale_authkey")
            self.assertFalse(auth_path.exists(), "temporary auth key was not removed")
            self.assertNotIn("fake-tailscale-key", (root / "args").read_text())

    def test_running_state_does_not_authenticate(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            result = self.run_script(root, "", "Running")
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertTrue((root / "notify").exists())
            self.assertFalse((root / "args").exists())

    def test_nix_skips_missing_key_and_uses_file_form(self):
        text = NETWORK.read_text()
        self.assertIn(
            "unitConfig.ConditionPathExists = config.services.tailscale.authKeyFile;",
            text,
        )
        self.assertIn("''${authKeyFileWithParams:-}", text)
        self.assertNotIn('[ -z "${authKeyFileWithParams:-}" ]', text)
        self.assertIn('tailscale up --auth-key "file:$authKeyFile"', text)
        self.assertNotIn('tailscale up --auth-key "$(cat ${cfg.authKeyFile})', text)
        self.assertIn('Restart = "on-failure";', text)
        self.assertIn('RestartSec = "5";', text)

    def test_failed_auth_retries_and_cleans_temp_key(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            params = "?preauthorized=true"
            result = self.run_script(root, params, "NeedsLogin", fail_once=True)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("tailscale up failed; retrying", result.stdout + result.stderr)
            self.assertTrue((root / "notify").exists())
            auth_path = Path((root / "captured-auth-path").read_text())
            self.assertNotEqual(auth_path, root / "tailscale_authkey")
            self.assertFalse(auth_path.exists(), "temporary auth key was not removed")
            self.assertEqual(
                (root / "captured-key").read_text(), "fake-tailscale-key" + params
            )
            self.assertEqual(list(root.glob("tmp.*")), [], "temporary auth key leaked")

    def run_watchdog(self, root, status_ok=True, backend="Running", stuck=True, curl_rc=0):
        mocks = root / "bin"
        mocks.mkdir()
        executable(
            mocks / "tailscale",
            "#!/bin/sh\n[ \"$MOCK_STATUS_OK\" = 1 ] || exit 1\nprintf '{}\\n'\n",
        )
        executable(
            mocks / "jq",
            textwrap.dedent(
                """\
                #!/bin/sh
                case "$*" in
                  *BackendState*) printf '%s\\n' "$MOCK_BACKEND" ;;
                  *Health*) [ "$MOCK_STUCK" = 1 ] ;;
                  *) exit 1 ;;
                esac
                """
            ),
        )
        executable(mocks / "curl", "#!/bin/sh\nexit \"$MOCK_CURL_RC\"\n")
        executable(
            mocks / "systemctl",
            "#!/bin/sh\nprintf '%s\\n' \"$*\" >>\"$MOCK_LOG\"\n",
        )
        log = root / "restart"
        env = os.environ.copy()
        env.update(
            {
                "PATH": str(mocks) + os.pathsep + env["PATH"],
                "MOCK_STATUS_OK": "1" if status_ok else "0",
                "MOCK_BACKEND": backend,
                "MOCK_STUCK": "1" if stuck else "0",
                "MOCK_CURL_RC": str(curl_rc),
                "MOCK_LOG": str(log),
            }
        )
        result = subprocess.run(
            ["bash", str(WATCHDOG)],
            env=env,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            check=False,
        )
        restarted = log.read_text() if log.exists() else ""
        return result, restarted

    def test_watchdog_restarts_only_when_stuck_and_control_reachable(self):
        with tempfile.TemporaryDirectory() as tmp:
            result, restarted = self.run_watchdog(Path(tmp))
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(restarted.strip(), "restart tailscaled.service")

        for name, kwargs in {
            "healthy": {"stuck": False},
            "not running": {"backend": "Stopped"},
            "control unreachable": {"curl_rc": 22},
            "status unavailable": {"status_ok": False},
        }.items():
            with self.subTest(name), tempfile.TemporaryDirectory() as tmp:
                result, restarted = self.run_watchdog(Path(tmp), **kwargs)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(restarted, "")

    def test_nix_wires_watchdog_timer_and_path(self):
        text = NETWORK.read_text()
        self.assertIn("systemd.timers.tailscale-watchdog", text)
        self.assertIn("tailscale-watchdog.sh", text)
        self.assertIn('OnCalendar = "*-*-* *:*:00";', text)
        self.assertIn("pkgs.curl", text)


if __name__ == "__main__":
    unittest.main()
