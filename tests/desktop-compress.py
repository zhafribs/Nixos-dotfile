#!/usr/bin/env python3
import importlib.machinery
import importlib.util
import os
import sys
sys.dont_write_bytecode = True
import tempfile
import types
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts/desktop/discord-compress"


def load_module():
    loader = importlib.machinery.SourceFileLoader("discord_compress", str(SCRIPT))
    spec = importlib.util.spec_from_loader(loader.name, loader)
    module = importlib.util.module_from_spec(spec)
    sys.modules[loader.name] = module
    loader.exec_module(module)
    return module


class DiscordCompressTests(unittest.TestCase):
    def test_failed_compression_preserves_existing_output(self):
        module = load_module()
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source = root / "clip.mp4"
            source.write_bytes(b"input")
            output = root / "existing.mp4"
            output.write_bytes(b"original")

            def fake_run_ffmpeg(command, quiet):
                target = command[-1]
                if target != os.devnull:
                    Path(target).write_bytes(b"x" * 5000)

            module.require_binary = lambda name: name
            module.probe_media = lambda ffprobe, input_path: module.MediaInfo(
                10.0, input_path.stat().st_size, 640, 360, False
            )
            module.run_ffmpeg = fake_run_ffmpeg
            args = types.SimpleNamespace(
                input=str(source),
                output=str(output),
                target_mb=0.001,
                safety_margin_mb=0.0,
                audio_kbps=96,
                max_dimension=1280,
                retries=1,
                preset="ultrafast",
                nice=0,
                quiet=True,
                force=True,
            )

            with self.assertRaises(SystemExit) as raised:
                module.compress(args)

            self.assertNotEqual(raised.exception.code, 0)
            self.assertEqual(output.read_bytes(), b"original")


if __name__ == "__main__":
    unittest.main()
