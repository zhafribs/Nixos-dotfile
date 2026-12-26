#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/home-runtime.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

extract_activation() {
  local marker="$1" output="$2" file="$3"
  sed -n "/$marker/,/^  '';$/p" "$ROOT/$file" | sed '1d;$d' >"$output"
}

expect_failure() {
  local message="$1"
  shift
  if "$@" >"$TMP/command.out" 2>&1; then
    fail "command unexpectedly succeeded: $*"
  fi
  grep -qi "$message" "$TMP/command.out" || {
    cat "$TMP/command.out" >&2
    fail "expected error matching '$message'"
  }
}

test_steam() {
  local block="$TMP/steam.sh" home
  extract_activation 'home\.activation\.steamDataLink' "$block" home/files.nix

  home="$TMP/steam-preserve"
  mkdir -p "$home/.steam/steam/steamui"
  printf 'generated\n' >"$home/.steam/steam/steamui/theme.css"
  printf 'do not delete\n' >"$home/.steam/steam/user-data"
  if HOME="$home" bash -euo pipefail "$block" >"$TMP/steam.err" 2>&1; then
    fail "Steam migration accepted a directory containing user data"
  fi
  grep -q 'Refusing' "$TMP/steam.err" || fail "Steam refusal did not explain itself"
  [ ! -L "$home/.steam/steam" ] || fail "Steam data directory was replaced"
  [ "$(cat "$home/.steam/steam/user-data")" = 'do not delete' ] || fail "Steam user data changed"
  [ -f "$home/.steam/steam/steamui/theme.css" ] || fail "generated Steam theme was removed"
  [ ! -e "$home/.local/share/Steam/steamui" ] || fail "Steam migration partially copied after refusal"

  home="$TMP/steam-migrate"
  mkdir -p "$home/.steam/steam/steamui"
  printf 'generated\n' >"$home/.steam/steam/steamui/theme.css"
  HOME="$home" bash -euo pipefail "$block"
  [ -L "$home/.steam/steam" ] || fail "Steam data link was not created"
  [ "$(readlink "$home/.steam/steam")" = "$home/.local/share/Steam" ] || fail "Steam data link has the wrong target"
  [ "$(cat "$home/.local/share/Steam/steamui/theme.css")" = 'generated' ] || fail "Steam theme was not migrated"
  HOME="$home" bash -euo pipefail "$block"
  [ -L "$home/.steam/steam" ] || fail "existing Steam data link was broken"
}

test_niri_binds() {
  local block="$TMP/niri-binds.sh" home target default
  extract_activation 'home\.activation\.niriBinds' "$block" home/niri/default.nix
  home="$TMP/niri-binds-home"
  target="$home/.config/niri/binds.kdl"
  default="$TMP/niri-binds-default.kdl"
  printf '// default binds\n' >"$default"
  python3 - "$block" "$home" "$default" <<'PY'
import pathlib, sys
block, home, default = sys.argv[1:]
text = pathlib.Path(block).read_text()
text = text.replace("${config.home.homeDirectory}", home)
text = text.replace('${pkgs.writeText "niri-binds-default.kdl" render.binds}', default)
text = text.replace("${pkgs.gnugrep}/bin/grep", "grep")
text = text.replace("${pkgs.gnused}/bin/sed", "sed")
pathlib.Path(block).write_text(text)
PY
  mkdir -p "${target%/*}"
  printf '    Mod+Ctrl+V hotkey-overlay-title="Toggle floating" { toggle-window-floating; }\n' >"$target"
  printf '    Mod+Shift+H hotkey-overlay-title="Hibernate" { spawn "systemctl hibernate"; }\n' >>"$target"
  printf '    Mod+Shift+P hotkey-overlay-title="Power off monitors" { power-off-monitors; }\n' >>"$target"
  printf '    Mod+Shift+Ctrl+P hotkey-overlay-title="Power on monitors" { power-on-monitors; }\n' >>"$target"
  printf '    Mod+Shift+Slash hotkey-overlay-title="Keybind cheatsheet" { spawn-sh "noctalia msg panel-toggle soul/umbriel-keybinds:panel"; }\n' >>"$target"
  printf '    Mod+Custom hotkey-overlay-title="Keep me" { custom; }\n' >>"$target"
  bash -euo pipefail "$block"
  grep -qF 'Mod+Shift+V hotkey-overlay-title="Toggle floating" { toggle-window-floating; }' "$target" ||
    fail "niriBinds did not update the floating keybind"
  ! grep -qF 'Mod+Ctrl+V' "$target" || fail "niriBinds kept the old floating keybind"
  grep -qF '{ spawn "systemctl" "hibernate"; }' "$target" ||
    fail "niriBinds did not split the hibernate command"
  ! grep -qF 'power-off-monitors' "$target" || fail "niriBinds kept the monitor-off keybind"
  ! grep -qF 'power-on-monitors' "$target" || fail "niriBinds kept the monitor-on keybind"
  grep -qF 'kenn/keybind-cheatsheet:cheatsheet' "$target" ||
    fail "niriBinds did not update the keybind cheatsheet"
  ! grep -qF 'soul/umbriel-keybinds:panel' "$target" ||
    fail "niriBinds kept the Umbriel keybind cheatsheet in Niri"
  grep -qF 'Mod+Custom' "$target" || fail "niriBinds lost a custom keybind"

  printf '    Mod+Custom hotkey-overlay-title="Keep me" { custom; }\n' >"$target"
  cp "$target" "$TMP/niri-binds-custom"
  bash -euo pipefail "$block"
  cmp -s "$target" "$TMP/niri-binds-custom" || fail "niriBinds rewrote a clean custom file"

  rm -f "$target"
  bash -euo pipefail "$block"
  cmp -s "$target" "$default" || fail "niriBinds did not seed a missing file"
}

test_noctalia_secret() {
  local block="$TMP/noctalia-secret.sh" home secret target
  extract_activation 'home\.activation\.noctaliaOpencodeGoUsageSecret' "$block" home/noctalia.nix
  home="$TMP/noctalia"
  secret="$home/.config/secrets/opencode-go-usage"
  target="$home/.config/noctalia/99-opencode-go-usage-secret.toml"
  mkdir -p "${secret%/*}" "${target%/*}"

  printf 'stale\n' >"$target"
  HOME="$home" bash -euo pipefail "$block"
  [ ! -e "$target" ] || fail "missing Noctalia secret left a stale fragment"

  printf 'stale\n' >"$target"
  : >"$secret"
  HOME="$home" bash -euo pipefail "$block"
  [ ! -e "$target" ] || fail "empty Noctalia secret left a stale fragment"

  printf 'test-key\r\n' >"$secret"
  HOME="$home" bash -euo pipefail "$block"
  grep -q '^api_key = "test-key"$' "$target" || fail "Noctalia secret fragment has the wrong key"
  [ "$(stat -c %a "$target")" = 600 ] || fail "Noctalia secret fragment is not mode 600"
  if find "${target%/*}" -maxdepth 1 -name '.99-opencode-go-usage.*' -print -quit | grep -q .; then
    fail "Noctalia secret temporary file was left behind"
  fi
}

test_stale_links() {
  local fixture="$TMP/links"
  mkdir -p "$fixture/repo/home/apps/niri" "$fixture/repo/home/apps/user-app" "$fixture/home/.config"
  ln -s "$fixture/repo/home/apps/niri" "$fixture/home/.config/niri"
  ln -s "$fixture/repo/home/apps/user-app" "$fixture/home/.config/user-app"
  ln -s '/nix/store/stale-managed' "$fixture/home/.config/kitty"
  ln -s '/nix/store/stale-user-link' "$fixture/home/.config/user-dangling"

  (
    HOME="$fixture/home"
    REPO="$fixture/repo"
    source "$ROOT/scripts/lib.sh"
    clean_stale_config_links
  )

  [ ! -e "$fixture/home/.config/niri" ] && [ ! -L "$fixture/home/.config/niri" ] || fail "managed old-layout link survived"
  [ ! -L "$fixture/home/.config/kitty" ] || fail "managed dangling store link survived"
  [ -L "$fixture/home/.config/user-app" ] || fail "unmanaged repo symlink was removed"
  [ -L "$fixture/home/.config/user-dangling" ] || fail "unmanaged dangling symlink was removed"
}

test_localsend_alias() {
  local fixture="$TMP/localsend" prefs="$TMP/localsend/org.localsend.localsend_app/shared_preferences.json"
  mkdir -p "${prefs%/*}"
  printf '{"flutter.ls_alias":"Cool Blueberry","keep":1}' >"$prefs"
  chmod 640 "$prefs"
  XDG_DATA_HOME="$fixture" python3 "$ROOT/scripts/desktop/localsend-alias" nixos-home
  python3 - "$prefs" <<'PY'
import json, os, sys
path = sys.argv[1]
assert json.load(open(path)) == {"flutter.ls_alias": "nixos-home", "keep": 1}
assert (os.stat(path).st_mode & 0o777) == 0o640
PY

  fixture="$TMP/localsend-new"
  XDG_DATA_HOME="$fixture" python3 "$ROOT/scripts/desktop/localsend-alias" nixos-work
  prefs="$fixture/org.localsend.localsend_app/shared_preferences.json"
  python3 - "$prefs" <<'PY'
import json, os, sys
path = sys.argv[1]
assert json.load(open(path)) == {"flutter.ls_alias": "nixos-work"}
assert (os.stat(path).st_mode & 0o777) == 0o600
PY
}

test_noctalia_reset() {
  local fixture="$TMP/noctalia-reset" bin="$TMP/noctalia-reset-bin" log settings real
  mkdir -p "$fixture/state/noctalia" "$bin"
  settings="$fixture/state/noctalia/settings.toml"
  real="$fixture/repo-settings.toml"
  log="$fixture/calls"
  cat >"$real" <<'EOF'
config_version = 20

[bar.default]
center = [ "clock" ]

[plugin_settings."avivbintangaringga/nix-monitor"]
update_command = "old"

[shell]
umbriel_audio_provider_enabled = true

    [shell.greeter_sync]
    auto_sync = true

[wallpaper.default]
path = "/tmp/old-wallpaper.jpg"

[widget.clock]
format = "%H:%M"
EOF
  ln -s "$real" "$settings"
  cat >"$bin/systemctl" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >>"$MOCK_LOG"
[ -f "$MOCK_SETTINGS" ] || exit 3
EOF
  chmod +x "$bin/systemctl"

  MOCK_LOG="$log" MOCK_SETTINGS="$settings" XDG_STATE_HOME="$fixture/state" PATH="$bin:$PATH" \
    bash "$ROOT/scripts/system/noctalia-reset.sh" >"$TMP/noctalia-reset.out"
  printf '%s\n' '--user stop noctalia.service' '--user start noctalia.service' >"$fixture/expected"
  cmp -s "$log" "$fixture/expected" ||
    fail "noctalia-reset did not stop and start the systemd service in order"
  [ -L "$settings" ] || fail "noctalia-reset replaced the settings.toml symlink"
  [ -f "$settings" ] || fail "noctalia-reset removed settings.toml instead of pruning it"
  grep -q '^\[bar.default\]' "$settings" || fail "noctalia-reset dropped bar state"
  grep -q '^\[widget.clock\]' "$settings" || fail "noctalia-reset dropped widget state"
  grep -q '^umbriel_audio_provider_enabled = true$' "$settings" || fail "noctalia-reset dropped shell state"
  ! grep -q '^\[plugin_settings\.' "$settings" || fail "noctalia-reset kept plugin_settings"
  ! grep -q '^\[wallpaper\.' "$settings" || fail "noctalia-reset kept wallpaper overrides"
  ! grep -q '^\[shell\.greeter_sync\]' "$settings" || fail "noctalia-reset kept greeter_sync override"
  find "$fixture/state/noctalia" -maxdepth 1 -name 'settings.toml.bak-*' -print -quit | grep -q . ||
    fail "noctalia-reset did not back up settings.toml"
}

test_noctalia_export() {
  local fixture="$TMP/noctalia-export" bin="$TMP/noctalia-export-bin"
  mkdir -p "$fixture" "$bin"
  cat >"$bin/noctalia" <<'EOF'
#!/bin/sh
if [ "$1" = config ] && [ "$2" = export ]; then
  printf '[shell]\nfoo = 1\n'
  if [ -z "${NOCTALIA_STATE_HOME:-}" ]; then
    printf '\n[plugin_settings."zumik3-del/opencode-go-usage"]\napi_key = "secret"\nrefresh_interval_sec = 60\n'
  fi
  exit 0
fi
exit 1
EOF
  chmod +x "$bin/noctalia"

  PATH="$bin:$PATH" bash "$ROOT/scripts/system/noctalia-export" >"$fixture/export"
  grep -q 'refresh_interval_sec = 60' "$fixture/export" || fail "noctalia-export dropped normal settings"
  ! grep -q 'api_key' "$fixture/export" || fail "noctalia-export leaked api_key"

  PATH="$bin:$PATH" bash "$ROOT/scripts/system/noctalia-diff" >"$fixture/diff" || true
  grep -q 'refresh_interval_sec = 60' "$fixture/diff" || fail "noctalia-diff missed runtime overrides"
  ! grep -q 'api_key' "$fixture/diff" || fail "noctalia-diff leaked api_key"
}

test_freeze_report() {
  local fixture="$TMP/freeze-report" bin="$TMP/freeze-report-bin" report
  mkdir -p "$fixture/home" "$bin"
  cat >"$bin/journalctl" <<'EOF'
#!/bin/sh
if [ "$1" = "-b" ] && [ "$2" = "-1" ]; then exit 1; fi
if [ "$1" = "--list-boots" ]; then echo "boot list"; exit 0; fi
echo "journal line"
EOF
  cat >"$bin/dmesg" <<'EOF'
#!/bin/sh
[ "${1:-}" = "--no-pager" ] && exit 64
echo "kernel ring buffer"
EOF
  cat >"$bin/systemctl" <<'EOF'
#!/bin/sh
echo "no failed units"
EOF
  chmod +x "$bin/journalctl" "$bin/dmesg" "$bin/systemctl"

  HOME="$fixture/home" PATH="$bin:$PATH" bash "$ROOT/scripts/system/freeze-report.sh" >/dev/null
  report=$(find "$fixture/home" -maxdepth 1 -type d -name 'freeze-report-*' -print -quit)
  [ -n "$report" ] || fail "freeze-report did not create a report directory"
  grep -qx 'kernel ring buffer' "$report/current-dmesg.log" ||
    fail "freeze-report lost the current kernel log"
}

test_pdf_compress_guard() {
  local dir="$TMP/pdf-compress"
  mkdir -p "$dir"
  printf 'source\n' >"$dir/in.pdf"
  ln -s "$dir/in.pdf" "$dir/out.pdf"
  if bash "$ROOT/scripts/desktop/pdf-compress" ebook "$dir/in.pdf" "$dir/out.pdf" >/dev/null 2>&1; then
    fail "pdf-compress accepted a symlink alias of the input"
  fi
  [ "$(cat "$dir/in.pdf")" = source ] || fail "pdf-compress damaged the source PDF"
}

test_ptw_locator() {
  local home="$TMP/ptw-home" ptw="$TMP/ptw-home/Moved/PTW copy" out
  mkdir -p "$ptw"
  printf '#!/usr/bin/env bash\necho "ran:$PWD:$*"\n' >"$ptw/ptw.py"
  chmod +x "$ptw/ptw.py"
  : >"$ptw/PTW 1234 Master.docx"
  : >"$ptw/shell.nix"
  out="$(HOME="$home" bash "$ROOT/scripts/desktop/ptw" 2026-12-14)"
  [ "$out" = "ran:$ptw:2026-12-14" ] ||
    fail "ptw alias did not run the moved folder: $out"
  mkdir -p "$TMP/ptw-empty"
  expect_failure 'PTW folder not found' env HOME="$TMP/ptw-empty" bash "$ROOT/scripts/desktop/ptw"
}

test_host_names() {
  local fixture="$TMP/host-cli" bad
  mkdir -p "$fixture/scripts/repo" "$fixture/bin" "$fixture/hosts"
  cp "$ROOT/activate.sh" "$fixture/activate.sh"
  cp "$ROOT/scripts/lib.sh" "$fixture/scripts/lib.sh"
  cp "$ROOT/scripts/repo/new-host.sh" "$fixture/scripts/repo/new-host.sh"
  cp -a "$ROOT/profiles" "$fixture/profiles"
  printf '#!/bin/sh\necho "sudo must not be called by validation tests" >&2\nexit 97\n' >"$fixture/bin/sudo"
  chmod +x "$fixture/bin/sudo"

  env PATH="$fixture/bin:$PATH" bash "$fixture/scripts/repo/new-host.sh" --help >"$TMP/new-host-help"
  grep -q '^Usage: new-host.sh' "$TMP/new-host-help" || fail "new-host --help is missing usage"
  expect_failure 'unknown option' env PATH="$fixture/bin:$PATH" bash "$fixture/scripts/repo/new-host.sh" --bogus

  for bad in '../escape' 'bad/name' '.' '..'; do
    expect_failure 'invalid host' env PATH="$fixture/bin:$PATH" bash "$fixture/scripts/repo/new-host.sh" "$bad"
    expect_failure 'invalid host' env PATH="$fixture/bin:$PATH" bash "$fixture/activate.sh" "$bad"
    expect_failure 'invalid host' env PATH="$fixture/bin:$PATH" bash "$fixture/activate.sh" --host "$bad"
  done
  expect_failure 'invalid profile' env PATH="$fixture/bin:$PATH" bash "$fixture/scripts/repo/new-host.sh" safe-host '../intel-nvidia'
  expect_failure 'invalid profile' env PATH="$fixture/bin:$PATH" bash "$fixture/activate.sh" --host safe-host --profile '../intel-nvidia'
}

test_opencode_skills_without_node() {
  local fixture="$TMP/opencode-skills" bin
  bin="$fixture/bin"
  mkdir -p "$fixture/repo/scripts/repo" "$fixture/repo/.opencode/skills/nixos-btw" \
    "$fixture/home/.config/opencode/skills-vendor/demo" "$bin"
  cp "$ROOT/scripts/repo/opencode-skills.sh" "$fixture/repo/scripts/repo/opencode-skills.sh"
  cat >"$fixture/repo/scripts/repo/opencode-skills.json" <<'EOF'
{"repos":[{"name":"demo","url":"https://example.invalid/demo.git"}],"skills":["demo"],"unhide":[]}
EOF
  : >"$fixture/repo/AGENTS.md"
  : >"$fixture/repo/.opencode/skills/nixos-btw/SKILL.md"
  ln -s "$(command -v nix-instantiate)" "$bin/nix-instantiate"

  env HOME="$fixture/home" PATH="$bin" "$(command -v bash)" \
    "$fixture/repo/scripts/repo/opencode-skills.sh" --check-vendor >"$TMP/opencode-skills.out"
  grep -q 'OpenCode skill repositories are installed.' "$TMP/opencode-skills.out" ||
    fail "opencode-skills --check-vendor did not parse the manifest without node"

  if env HOME="$fixture/home" PATH="$bin" "$(command -v bash)" \
    "$fixture/repo/scripts/repo/opencode-skills.sh" >"$TMP/opencode-skills-noarg.out" 2>&1; then
    fail "opencode-skills accepted no arguments"
  fi
  [ ! -e "$fixture/home/.config/opencode/opencode.jsonc" ] ||
    fail "opencode-skills created legacy opencode.jsonc"
}

test_install_existing_continues_after_skill_sync_failure() {
  local fixture="$TMP/install-existing" bin
  bin="$fixture/bin"
  mkdir -p "$fixture/scripts/repo" "$bin"
  cp "$ROOT/install.sh" "$fixture/install.sh"
  cp "$ROOT/scripts/lib.sh" "$fixture/scripts/lib.sh"
  : >"$fixture/flake.nix"
  cat >"$fixture/scripts/repo/opencode-skills.sh" <<'EOF'
#!/usr/bin/env bash
echo "simulated skill sync failure" >&2
exit 1
EOF
  cat >"$fixture/activate.sh" <<'EOF'
#!/usr/bin/env bash
printf 'activated\n' >"$MARKER"
EOF
  for cmd in opencode nixos-rebuild sudo; do
    printf '#!/bin/sh\nexit 0\n' >"$bin/$cmd"
    chmod +x "$bin/$cmd"
  done

  if ! env MARKER="$fixture/activated" PATH="$bin:$PATH" bash "$fixture/install.sh" \
    >"$TMP/install-existing.out" 2>&1; then
    cat "$TMP/install-existing.out" >&2
    fail "install.sh stopped before activate when skill sync failed"
  fi
  [ -f "$fixture/activated" ] || fail "install.sh never reached activate.sh"
  grep -qi 'continuing' "$TMP/install-existing.out" ||
    fail "install.sh did not explain the skipped skill sync"
}

if [ "$#" -eq 0 ]; then
  set -- steam noctalia-secret niri-binds stale-links localsend-alias \
    noctalia-reset noctalia-export freeze-report pdf-compress-guard ptw-locator host-names \
    opencode-skills-without-node install-existing-continues-after-skill-sync-failure
fi
for test_name in "$@"; do
  "test_${test_name//-/_}"
  echo "PASS: $test_name"
done
