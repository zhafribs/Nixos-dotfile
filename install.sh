#!/usr/bin/env bash
# One-command installer for this NixOS config.
#
#   bash install.sh              # existing NixOS: install skills + switch
#   bash install.sh --fresh      # from the live ISO: interactive whole-disk install
#   bash install.sh --fresh --minimal  # stage 1 only: bootable base, finish after reboot
#   bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh)
#   bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh
#
# Run as your normal user, not root. The script uses sudo when needed.
set -euo pipefail

SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
[ "$SCRIPT_DIR" = "${BASH_SOURCE[0]}" ] && SCRIPT_DIR="."
REPO="$(cd "$SCRIPT_DIR" && pwd)"

# When piped/process-substituted, clone the repo and re-run the local script.
if [ ! -f "$REPO/flake.nix" ] || [ ! -f "$REPO/scripts/lib.sh" ]; then
  [ "$(id -u)" -ne 0 ] || {
    echo "error: Run this as your normal user, not root. The script uses sudo when needed." >&2
    exit 1
  }
  REPO_URL="https://github.com/zhafribs/Nixos-dotfile.git"
  if [ -n "${NIXOS_DOTFILES_DIR:-}" ] && [ "${NIXOS_DOTFILES_DIR%/}" != "$HOME/nixos-btw" ]; then
    echo "error: NIXOS_DOTFILES_DIR is not supported; clone to $HOME/nixos-btw." >&2
    exit 1
  fi
  REPO="$HOME/nixos-btw"
  if [ ! -f "$REPO/flake.nix" ] || [ ! -f "$REPO/install.sh" ]; then
    if [ -e "$REPO" ] && [ -n "$(ls -A "$REPO" 2>/dev/null || true)" ]; then
      echo "error: '$REPO' exists but is not the Nixos-dotfile repo; move it aside." >&2
      exit 1
    fi
    echo "Cloning Nixos-dotfile into $REPO ..."
    if command -v git >/dev/null 2>&1; then
      git clone "$REPO_URL" "$REPO"
    elif command -v nix-shell >/dev/null 2>&1; then
      printf -v quoted_repo '%q' "$REPO"
      nix-shell -p git --run "git clone $REPO_URL $quoted_repo"
    else
      echo "error: git is missing and nix-shell is unavailable; install git first." >&2
      exit 1
    fi
  fi
  [ -f "$REPO/install.sh" ] || {
    echo "error: '$REPO/install.sh' was not found after clone." >&2
    exit 1
  }
  # A previous one-liner run may have left an older clone behind; bring it to
  # the pushed tip so re-running the curl command picks up installer fixes.
  if command -v git >/dev/null 2>&1; then
    git -C "$REPO" pull --ff-only --quiet ||
      echo "note: could not update the existing clone; continuing with it as-is." >&2
  elif command -v nix-shell >/dev/null 2>&1; then
    printf -v quoted_repo '%q' "$REPO"
    nix-shell -p git --run "git -C $quoted_repo pull --ff-only --quiet" ||
      echo "note: could not update the existing clone; continuing with it as-is." >&2
  else
    echo "note: git is unavailable; continuing with the existing clone as-is." >&2
  fi
  exec bash "$REPO/install.sh" "$@"
fi

# shellcheck source=scripts/lib.sh
source "$REPO/scripts/lib.sh"

usage() {
  cat <<'EOF'
Usage: install.sh [--fresh] [--minimal] [--dry-run]

  (no option)  install the OpenCode skills, then rebuild this NixOS system
  --fresh      interactive fresh NixOS install from the live ISO:
               choose disk, filesystem, EFI, swap, username and hostname;
               partitions/formats/mounts automatically, then runs nixos-install
  --minimal    with --fresh: install only a bootable base (Limine, user,
               NetworkManager, git/curl) and finish the full config from the
               installed system with `bash ~/nixos-btw/activate.sh`
  --dry-run    with --fresh: show the plan and prompts without touching disks
EOF
}

die() {
  echo "error: $*" >&2
  exit 1
}

MODE=install
DRY_RUN=0
MINIMAL=0
while [ $# -gt 0 ]; do
  case "$1" in
    "" | --install) MODE=install ;;
    --fresh) MODE=fresh ;;
    --minimal) MINIMAL=1 ;;
    --dry-run) DRY_RUN=1 ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
  shift
done
if [ "$DRY_RUN" = 1 ] && [ "$MODE" != fresh ]; then
  die "--dry-run is only supported with --fresh"
fi
if [ "$MINIMAL" = 1 ] && [ "$MODE" != fresh ]; then
  die "--minimal is only supported with --fresh"
fi

[ "$(id -u)" -ne 0 ] || die "Run this as your normal user, not root. The script uses sudo when needed."
command -v nixos-rebuild >/dev/null 2>&1 || die "This is not NixOS. Boot the NixOS ISO first."
command -v sudo >/dev/null 2>&1 || die "sudo is missing."

# ---------------------------------------------------------------- fresh ----
if [ "$MODE" = fresh ]; then
  fresh_args=("$REPO")
  [ "$DRY_RUN" = 1 ] && fresh_args+=(--dry-run)
  [ "$MINIMAL" = 1 ] && fresh_args+=(--minimal)
  exec bash "$REPO/scripts/repo/fresh-install.sh" "${fresh_args[@]}"
fi

# -------------------------------------------------------------- install ----
if command -v opencode >/dev/null 2>&1; then
  echo "Syncing OpenCode skill repositories ..."
  if ! bash "$REPO/scripts/repo/opencode-skills.sh" --vendor-only; then
    echo "warning: could not sync OpenCode skill repositories; continuing (activate.sh retries after the switch)." >&2
  fi
else
  echo "opencode is not installed yet; the rebuild will install it."
fi

echo
echo "Applying the NixOS configuration ..."
bash "$REPO/activate.sh"

echo
echo "Done. The repo and its skills are installed."
