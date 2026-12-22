# Contributing

## Before you edit

1. Read `handoff.md` for the live state, known issues, and pending checks.
2. Check the vendor tree used by the OpenCode skill setup:

   ```bash
   bash scripts/repo/opencode-skills.sh --check-vendor
   ```

3. For a machine-specific change, read `hosts/<name>/` and the matching
   `profiles/` entry first.

## Find the file

Use [docs/where-to-edit.md](docs/where-to-edit.md). For module boundaries and
import hubs, see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Rules

- Smallest change that solves the task; no extra options or abstractions.
- Never regenerate or delete `hosts/<name>/hardware-configuration.nix` without
  confirming the disk layout and keeping a backup.
- Do not commit secrets. `secrets/` is ignored; keep tokens on the Ventoy stick.
- Separate refactors from behavior changes; one logical change per commit.
- Prefer conventional commit messages (`luciole: ...`, `icons: ...`,
  `update: ...`).

## Verify before claiming done

Run these for any Nix change:

```bash
nix fmt
nix run nixpkgs#statix -- check .
nix flake check --no-build
nix eval .#nixosConfigurations.intel-nvidia.config.system.build.toplevel.drvPath
nix eval .#nixosConfigurations.intel-nvidia-laptop.config.system.build.toplevel.drvPath
```

Run `bash -n` on changed shell scripts and `bash tests/run.sh` for the
installer/boot/runtime regressions. To build the full system without
switching:

```bash
nix build --no-link .#nixosConfigurations.intel-nvidia-laptop.config.system.build.toplevel
```

Apply changes with `bash activate.sh`. The `update`, `push`, and `verify` shell
commands live in `home/cli.nix`; the maintenance agent cannot run `sudo`,
`activate.sh`, or `nixos-rebuild`, but commits and pushes when asked after
verification.

## Pull request / handoff note

Report what was verified and what was not, plus any risk the next person must
know. Update `handoff.md` when the live state changes.
