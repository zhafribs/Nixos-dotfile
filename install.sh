#!/usr/bin/env bash
# One-command installer for this NixOS config.
#
#   bash install.sh              # existing NixOS: install skills + switch
#   bash install.sh --fresh      # from the ISO: install onto a mounted /mnt
#
# Run as your normal user, not root. The script uses sudo when needed.
set -euo pipefail

SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
[ "$SCRIPT_DIR" = "${BASH_SOURCE[0]}" ] && SCRIPT_DIR="."
REPO="$(cd "$SCRIPT_DIR" && pwd)"
# shellcheck source=scripts/lib.sh
source "$REPO/scripts/lib.sh"

usage() {
  cat <<'EOF'
Usage: install.sh [--fresh]

  (no option)  install the OpenCode skills, then rebuild this NixOS system
  --fresh      install NixOS onto /mnt from the live ISO
               (partition and mount /mnt yourself first)
EOF
}

die() {
  echo "error: $*" >&2
  exit 1
}

case "${1:-}" in
  "" | --install) MODE=install ;;
  --fresh) MODE=fresh ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    usage
    exit 2
    ;;
esac

[ "$(id -u)" -ne 0 ] || die "Run this as your normal user, not root. The script uses sudo when needed."
command -v nixos-rebuild >/dev/null 2>&1 || die "This is not NixOS. Boot the NixOS ISO first."
command -v sudo >/dev/null 2>&1 || die "sudo is missing."

# ---------------------------------------------------------------- fresh ----
if [ "$MODE" = fresh ]; then
  [ -d /mnt/etc ] || die "/mnt is not a mounted NixOS root. Partition and mount it first."
  [ -f "$REPO/flake.nix" ] || die "flake.nix not found in $REPO"

  detect_hardware
  profile="$DETECTED_PROFILE"
  host="$profile"
  if [ -d "$REPO/hosts/$host" ]; then
    host="$profile-$(date +%Y%m%d-%H%M%S)"
  fi

  read -rp "Username for the new system [nixos]: " username
  username="${username:-nixos}"
  while ! valid_username "$username"; do
    echo "Use letters, numbers, _ or -; max 32 characters." >&2
    read -rp "Username for the new system [nixos]: " username
    username="${username:-nixos}"
  done

  read -rp "Hostname for the new system [nixos-${profile}]: " hostname
  hostname="${hostname:-nixos-${profile}}"
  while ! valid_hostname "$hostname"; do
    echo "Use letters, numbers or -; max 63 characters." >&2
    read -rp "Hostname for the new system [nixos-${profile}]: " hostname
    hostname="${hostname:-nixos-${profile}}"
  done

  echo
  echo "Detected hardware: $profile"
  echo "Install target:    /mnt"
  echo "New user:          $username"
  echo "Hostname:          $hostname"
  echo "This writes NixOS to /mnt and does not partition anything."
  read -rp "Continue? [y/N] " answer
  case "$answer" in
    y | Y | yes | YES) ;;
    *) echo "Cancelled."; exit 1 ;;
  esac

  NIXOS_ROOT=/mnt MY_USERNAME="$username" MY_HOSTNAME="$hostname" \
    bash "$REPO/scripts/repo/new-host.sh" "$host" "$profile"

  echo
  echo "Installing NixOS to /mnt ..."
  sudo nixos-install --flake "path:$REPO#$host"

  echo
  echo "Set the login password for '$username':"
  sudo nixos-enter --root /mnt -c "passwd '$username'"

  # Keep the repo in the new user's home so the next step is a single command.
  sudo mkdir -p "/mnt/home/$username"
  sudo cp -a "$REPO" "/mnt/home/$username/nixos-btw"
  sudo nixos-enter --root /mnt \
    -c "chown -R '$username:users' '/home/$username/nixos-btw'" 2>/dev/null || true

  # Copy the portable tokens so the first boot already has GitHub, Tailscale
  # and OpenCode credentials.
  if secrets_dir=$(ventoy_dir); then
    for name in github_token tailscale_authkey opencode-auth.json opencode-go-usage; do
      [ -f "$secrets_dir/secrets/$name" ] || continue
      sudo install -Dm600 "$secrets_dir/secrets/$name" "/mnt/home/$username/.config/secrets/$name"
    done
    sudo nixos-enter --root /mnt \
      -c "chown -R '$username:users' '/home/$username/.config/secrets'" 2>/dev/null || true
  fi

  echo
  echo "NixOS is installed."
  echo "1. Reboot and remove the USB."
  echo "2. Log in as '$username'."
  echo "3. Run: bash ~/nixos-btw/install.sh"
  exit 0
fi

# -------------------------------------------------------------- install ----
if command -v opencode >/dev/null 2>&1; then
  echo "Syncing OpenCode skill repositories ..."
  bash "$REPO/scripts/repo/opencode-skills.sh" --vendor-only
else
  echo "opencode is not installed yet; the rebuild will install it."
fi

echo
echo "Applying the NixOS configuration ..."
bash "$REPO/activate.sh"

echo
echo "Done. The repo and its skills are installed."
