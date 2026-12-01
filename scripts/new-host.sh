#!/usr/bin/env bash
# Add a new machine to this flake.
#
#   bash ~/nixos-btw/scripts/new-host.sh my-laptop
#
# Run this ON the target machine (from the cloned folder). It generates
# hosts/<name>/hardware-configuration.nix, creates hosts/<name>/default.nix
# from a template and makes it the current host.
set -euo pipefail

name="${1:?usage: new-host.sh <hostname>}"
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dir="$repo/hosts/$name"

if [ -e "$dir" ]; then
  echo "Host already exists: $dir" >&2
  exit 1
fi

mkdir -p "$dir"
sudo nixos-generate-config --show-hardware-config > "$dir/hardware-configuration.nix"

cat > "$dir/default.nix" <<EOF
{ config, lib, pkgs, nixos-hardware, ... }:

{
  imports = [
    ./hardware-configuration.nix

    # Pick the profiles for this machine from
    # https://github.com/NixOS/nixos-hardware (see ../../examples/):
    # nixos-hardware.nixosModules.common-cpu-intel
    # nixos-hardware.nixosModules.common-gpu-amd
    # nixos-hardware.nixosModules.common-pc-laptop
    # nixos-hardware.nixosModules.common-pc-ssd
  ];

  networking.hostName = "$name";

  # Set this to the NixOS release you installed from; never change it later.
  system.stateVersion = "26.11";

  my.username = "$(id -un)";
}
EOF

echo "$name" > "$repo/current-host"

echo "Created $dir"
echo "1. Edit $dir/default.nix and enable the right CPU/GPU profiles."
echo "2. Run: bash $repo/activate.sh $name"
