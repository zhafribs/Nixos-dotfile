#!/usr/bin/env bash
# Save/restore the CUDA ONNX Runtime + OBS background plugins as a portable
# binary cache. Run `save` on the desktop, upload the directory (or tarball),
# then `restore` on the new PC and rebuild. Paths are pinned by store path, so
# the other machine must use the same flake commit/nixpkgs.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO"
HOST="${OBS_CACHE_HOST:-$(cat "$REPO/current-host" 2>/dev/null || echo intel-nvidia)}"

paths() {
  nix eval --json ".#nixosConfigurations.$HOST.config.programs.obs-studio.plugins" \
    --apply 'ps: map (p: p.outPath) (builtins.filter (p: builtins.elem (p.pname or "") ["obs-backgroundremoval" "obs-ai-matting" "obs-frackground"]) ps)' |
    python3 -c 'import json,sys; print("\n".join(json.load(sys.stdin)))'
}

case "${1:-}" in
  save)
    dir="${2:-$HOME/obs-cuda-cache}"
    mkdir -p "$dir"
    mapfile -t p < <(paths)
    ((${#p[@]})) || {
      echo "no background plugins found for host $HOST" >&2
      exit 1
    }
    printf 'host=%s\n' "$HOST"
    printf 'paths:\n'
    printf '  %s\n' "${p[@]}"
    nix copy --to "file://$dir" "${p[@]}"
    printf '%s\n' "${p[@]}" >"$dir/paths.txt"
    echo
    echo "cache:  $dir"
    echo "upload: tar -C \"$dir\" -czf obs-cuda-cache.tar.gz ."
    ;;
  restore)
    dir="${2:?usage: $0 restore <cache-dir>}"
    [[ -f "$dir/paths.txt" ]] || {
      echo "$dir/paths.txt not found" >&2
      exit 1
    }
    mapfile -t p <"$dir/paths.txt"
    nix copy --from "file://$dir" "${p[@]}"
    echo "restored ${#p[@]} path(s); run activate.sh next"
    ;;
  size)
    mapfile -t p < <(paths)
    nix path-info -S "${p[@]}" 2>/dev/null
    ;;
  *)
    echo "usage: $0 {save [dir]|restore <cache-dir>|size}" >&2
    exit 1
    ;;
esac
