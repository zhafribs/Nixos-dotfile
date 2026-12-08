#!/usr/bin/env bash
# Save a small binary cache of ONLY the custom CUDA ONNX Runtime + OBS
# plugins. The full closure is copied locally, then pruned; CUDA/cuDNN, OBS
# and the compiler libs come from cache.nixos.org/cache.nixos-cuda.org.
# `fetch` prefers the public GitHub release in zhafribs/obs-cuda-cache and
# falls back to the legacy tag and Google Drive. `save` builds the cache,
# `publish` uploads it under a fingerprint of the custom ORT/plugin outputs.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO"
HOST="${OBS_CACHE_HOST:-$(cat "$REPO/current-host" 2>/dev/null || echo intel-nvidia)}"
DIR="${OBS_CACHE_DIR:-$HOME/obs-cuda-cache}"
CACHE_REPO="${OBS_CACHE_REPO:-zhafribs/obs-cuda-cache}"
LEGACY_TAG="obs-cuda-cache-61ee68f"
LEGACY_HASH="2ceefe16fd57aa26ff20ec7b1b3008d40afefaf0d61807e2aeb6b704293c1a26"
DRIVE_URL="https://drive.usercontent.google.com/download?id=1BQKZY1ofs5VDZuCOdVHcEnSdr8o1Soa7&export=download&confirm=t"
DRIVE_HASH="efb8a0025d449ae1fb5151bdb24cf4b6935e5bf69ed944162572257a41cdd66f"

plugins() {
  nix eval --json ".#nixosConfigurations.$HOST.config.programs.obs-studio.plugins" \
    --apply 'ps: map (p: p.outPath) (builtins.filter (p: builtins.elem (p.pname or "") ["obs-backgroundremoval" "obs-ai-matting"]) ps)' |
    python3 -c 'import json,sys; print("\n".join(json.load(sys.stdin)))'
}

ort_paths() {
  local p
  for p in "$@"; do nix-store -q --references "$p"; done |
    grep 'onnxruntime-' | sort -u
}

# Cache fingerprint: the plugin outputs change when the plugins, their
# dependencies or the custom ONNX Runtime change. Evaluating them does not
# require the outputs to be in the store, so a fresh host can compute it too.
cache_key() {
  local p
  mapfile -t p < <(plugins)
  ((${#p[@]})) || return 1
  printf '%s\n' "${p[@]}" | sort | sha256sum | cut -c1-12
}

case "${1:-}" in
  save)
    dir="${2:-$DIR}"
    tmp="$dir.tmp"
    rm -rf "$tmp"
    mkdir -p "$tmp"
    mapfile -t p < <(plugins)
    ((${#p[@]})) || { echo "no background plugins found for host $HOST" >&2; exit 1; }
    mapfile -t o < <(ort_paths "${p[@]}")
    ((${#o[@]})) || { echo "could not find the ONNX Runtime reference" >&2; exit 1; }
    all=("${p[@]}" "${o[@]}")
    printf 'host=%s\npaths:\n' "$HOST"
    printf '  %s\n' "${all[@]}"
    echo "copying full closure locally (temporary, not uploaded)..."
    nix copy --to "file://$tmp" "${all[@]}"

    # Keep only the custom ORT/plugin narinfo + NARs.
    keep_hashes=()
    for path in "${all[@]}"; do keep_hashes+=("$(basename "$path" | cut -c1-32)"); done
    for f in "$tmp"/*.narinfo; do
      h="$(basename "$f" .narinfo)"
      if ! printf '%s\n' "${keep_hashes[@]}" | grep -qx "$h"; then rm -f "$f"; fi
    done
    keep_urls=()
    for h in "${keep_hashes[@]}"; do
      url="$(sed -n 's/^URL: //p' "$tmp/$h.narinfo" | head -1)"
      [ -n "$url" ] && keep_urls+=("$url")
    done
    if [ -d "$tmp/nar" ]; then
      find "$tmp/nar" -type f | while read -r f; do
        rel="nar/$(basename "$f")"
        if ! printf '%s\n' "${keep_urls[@]}" | grep -qx "$rel"; then rm -f "$f"; fi
      done
    fi
    rm -rf "$dir"
    mv "$tmp" "$dir"
    printf '%s\n' "${all[@]}" >"$dir/paths.txt"
    echo
    echo "cache: $dir ($(du -sh "$dir" | cut -f1))"
    echo "publish: $0 publish \"$dir\""
    echo "CUDA/cuDNN are excluded; the new PC gets them from"
    echo "cache.nixos-cuda.org, which activate.sh passes on the first switch."
    ;;
  publish)
    dir="${2:-$DIR}"
    [[ -f "$dir/paths.txt" ]] || {
      echo "cache not found at $dir; run 'save' first." >&2
      exit 1
    }
    command -v gh >/dev/null || {
      echo "gh not found; it is needed to publish the release." >&2
      exit 1
    }
    key="$(cache_key)" || {
      echo "could not evaluate the plugin paths for host $HOST." >&2
      exit 1
    }
    mapfile -t expected < <(plugins)
    for p in "${expected[@]}"; do
      if ! grep -qxF "$p" "$dir/paths.txt"; then
        echo "cache $dir does not contain $p; run 'save' first." >&2
        exit 1
      fi
    done
    tag="obs-cuda-cache-$key"
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    tar -C "$dir" -czf "$tmp/obs-cuda-cache.tar.gz" .
    (cd "$tmp" && sha256sum obs-cuda-cache.tar.gz >obs-cuda-cache.tar.gz.sha256)
    notes="Partial Nix binary cache for the custom CUDA ONNX Runtime and OBS plugins.

- key: $key (fingerprint of the custom ORT/plugin outputs)
- flake: $(git -C "$REPO" rev-parse --short HEAD 2>/dev/null || echo unknown)
- Use scripts/obs-cuda-cache.sh fetch on another CUDA host.
- CUDA/cuDNN are not included; they come from cache.nixos-cuda.org."
    if gh release view "$tag" --repo "$CACHE_REPO" >/dev/null 2>&1; then
      gh release upload "$tag" "$tmp/obs-cuda-cache.tar.gz" "$tmp/obs-cuda-cache.tar.gz.sha256" --repo "$CACHE_REPO" --clobber
    else
      gh release create "$tag" "$tmp/obs-cuda-cache.tar.gz" "$tmp/obs-cuda-cache.tar.gz.sha256" --repo "$CACHE_REPO" --title "OBS CUDA cache $key" --notes "$notes"
    fi
    echo "published: https://github.com/$CACHE_REPO/releases/tag/$tag"
    ;;
  fetch)
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT

    try_cache() {
      local label="$1" url="$2" hash="$3"
      echo "downloading the 279 MB cache from $label..."
      if ! curl -L --fail --retry 2 -o "$tmp/obs-cuda-cache.tar.gz" "$url"; then
        echo "$label download failed." >&2
        return 1
      fi
      if ! echo "$hash  $tmp/obs-cuda-cache.tar.gz" | sha256sum -c -; then
        echo "$label checksum failed." >&2
        rm -f "$tmp/obs-cuda-cache.tar.gz"
        return 1
      fi
    }

    downloaded=0
    key="$(cache_key 2>/dev/null || true)"
    if [ -n "$key" ]; then
      tag="obs-cuda-cache-$key"
      base="https://github.com/$CACHE_REPO/releases/download/$tag"
      echo "cache fingerprint: $tag"
      if curl -fsSL --retry 2 "$base/obs-cuda-cache.tar.gz.sha256" -o "$tmp/obs-cuda-cache.tar.gz.sha256" 2>/dev/null; then
        hash="$(cut -d' ' -f1 "$tmp/obs-cuda-cache.tar.gz.sha256" | head -1)"
        if [[ "$hash" =~ ^[0-9a-f]{64}$ ]] && try_cache "GitHub $tag" "$base/obs-cuda-cache.tar.gz" "$hash"; then
          downloaded=1
        fi
      fi
    else
      echo "warning: could not evaluate the plugin paths; trying the legacy cache." >&2
    fi

    if [ "$downloaded" -eq 0 ]; then
      echo "no cache release for this exact build; trying the legacy release." >&2
      if try_cache "GitHub $LEGACY_TAG" "https://github.com/$CACHE_REPO/releases/download/$LEGACY_TAG/obs-cuda-cache.tar.gz" "$LEGACY_HASH"; then
        downloaded=1
      fi
    fi

    if [ "$downloaded" -eq 0 ]; then
      echo "trying the Google Drive fallback." >&2
      if try_cache "Google Drive" "$DRIVE_URL" "$DRIVE_HASH"; then
        downloaded=1
      fi
    fi

    if [ "$downloaded" -eq 0 ]; then
      echo "no usable cache found; build the ONNX Runtime locally." >&2
      exit 1
    fi

    rm -rf "$DIR"
    mkdir -p "$DIR"
    tar -xzf "$tmp/obs-cuda-cache.tar.gz" -C "$DIR"

    if [ -n "$key" ]; then
      mapfile -t expected < <(plugins 2>/dev/null || true)
      for p in "${expected[@]}"; do
        if ! grep -qxF "$p" "$DIR/paths.txt" 2>/dev/null; then
          echo "warning: the cache does not contain $p; it is from a different build." >&2
          echo "         Run 'publish' on the machine that built this ORT, or expect a local compile." >&2
        fi
      done
    fi

    echo "cache: $DIR"
    echo "run activate.sh next"
    ;;
  key)
    echo "obs-cuda-cache-$(cache_key)"
    ;;
  check)
    tag="obs-cuda-cache-$(cache_key)"
    url="https://github.com/$CACHE_REPO/releases/download/$tag/obs-cuda-cache.tar.gz.sha256"
    if curl -fsIL --retry 2 "$url" -o /dev/null 2>/dev/null; then
      echo "available: $tag"
    else
      echo "missing: $tag"
      echo "run 'publish' on the machine that built this ORT."
      exit 1
    fi
    ;;
  restore)
    dir="${2:-$DIR}"
    [[ -f "$dir/paths.txt" ]] || { echo "$dir/paths.txt not found" >&2; exit 1; }
    echo "cache ready at $dir"
    echo "place/extract it at ~/obs-cuda-cache, then run activate.sh"
    ;;
  size)
    mapfile -t p < <(plugins)
    mapfile -t o < <(ort_paths "${p[@]}")
    nix path-info --size "${p[@]}" "${o[@]}" 2>/dev/null |
      awk '{s+=$2} END {printf "custom paths (CUDA excluded): %.0f MB\n", s/1e6}'
    ;;
  *)
    echo "usage: $0 {save [dir]|publish [dir]|fetch|key|check|restore <cache-dir>|size}" >&2
    exit 1
    ;;
esac
