# Scripts

Grouped by what they act on:

| Folder | Purpose |
| --- | --- |
| `repo/` | Maintain this repository: `git-sync.sh`, `new-host.sh`, `update-phonebox.sh`, `update-mailcraft.sh`, `opencode-skills.sh`, `nix-source-fallback.sh` |
| `system/` | Machine lifecycle: hardware detection, boot entries, Limine cleanup, wallpaper sync, Noctalia reset/export/diff, PhoneBox/Flatpak sync, Proton Drive lock cleanup |
| `desktop/` | User-facing CLI helpers wrapped in `home/cli.nix`: PDF/Discord compression, OCR, QR, colour pick, window shot, microphone toggle, PhoneBox save, Niri output persistence (`niri-output-save`), interactive YouTube-to-MP3 wizard (`ytmp3`) and filename normalizer (`ytmp3-names`) |
| `data/` | Data files read by scripts (`flatpak-apps.txt`) |
| `lib.sh` | Shared shell helpers sourced by activation and host scripts |

All scripts are run from the repo root (for example
`bash scripts/system/detect-hardware.sh --human`). Shell scripts use
`set -euo pipefail` and `bash -n` must pass after edits.
