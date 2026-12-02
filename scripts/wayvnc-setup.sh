#!/usr/bin/env bash
# One-time WayVNC setup: self-signed TLS certificate + password.
#
#   ~/nixos-btw/scripts/wayvnc-setup.sh
#
# Result: ~/.config/wayvnc/config (mode 600) with auth on port 5900.
# Nothing secret is written into the NixOS repo.
set -euo pipefail

dir="${XDG_CONFIG_HOME:-$HOME/.config}/wayvnc"
mkdir -p "$dir"
chmod 700 "$dir"

if [ ! -s "$dir/tls_key.pem" ] || [ ! -s "$dir/tls_cert.pem" ]; then
  openssl req -x509 -newkey rsa:4096 -nodes -sha256 -days 3650 \
    -keyout "$dir/tls_key.pem" -out "$dir/tls_cert.pem" -subj "/CN=wayvnc"
  chmod 600 "$dir/tls_key.pem"
fi

read -r -s -p "VNC password for your phone: " pass
echo
[ -n "$pass" ] || {
  echo "password must not be empty" >&2
  exit 1
}

cat >"$dir/config" <<EOF
address=0.0.0.0
port=5900
enable_auth=true
certificate_file=$dir/tls_cert.pem
private_key_file=$dir/tls_key.pem
password=$pass
EOF
chmod 600 "$dir/config"

echo "WayVNC configured for this Wi-Fi."
echo "Start it now with: wayvnc"
echo "(it also starts automatically at login from now on)"
