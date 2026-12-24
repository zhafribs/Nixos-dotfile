#!/usr/bin/env bash
# Restart tailscaled when its control TCP connection is dead but the network works.
set -euo pipefail

status="$(tailscale status --json --peers=false 2>/dev/null)" || exit 0
[ "$(jq -r '.BackendState // empty' <<<"$status")" = "Running" ] || exit 0
jq -e 'any(.Health[]?; contains("Unable to connect to the Tailscale coordination server"))' <<<"$status" >/dev/null || exit 0
curl -fsS --max-time 10 -o /dev/null https://controlplane.tailscale.com/ || exit 0

echo "Tailscale control connection stuck; restarting tailscaled"
systemctl restart tailscaled.service
