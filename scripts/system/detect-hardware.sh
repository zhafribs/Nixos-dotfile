#!/usr/bin/env bash
# Detect this machine's CPU / GPU / form factor and print a profile name.
#
#   bash scripts/system/detect-hardware.sh            # KEY=VALUE lines (machine readable)
#   bash scripts/system/detect-hardware.sh --human    # friendly summary
#
# Override an uncertain NVIDIA generation:
#   NVIDIA_GENERATION=pascal bash scripts/system/detect-hardware.sh
set -euo pipefail

SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
[ "$SCRIPT_DIR" = "${BASH_SOURCE[0]}" ] && SCRIPT_DIR="."
REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"
# shellcheck source=scripts/lib.sh
source "$REPO/scripts/lib.sh"

detect_hardware

case "${1:-}" in
  -h | --human)
    printf 'CPU:       %s\n' "$DETECTED_CPU"
    if [ "$DETECTED_GPU" = nvidia ]; then
      printf 'GPU:       nvidia (%s)\n' "$DETECTED_NVIDIA_GENERATION"
    else
      printf 'GPU:       %s\n' "$DETECTED_GPU"
    fi
    printf 'Form:      %s\n' "$DETECTED_FORM_FACTOR"
    printf 'iGPU:      intel=%s amd=%s\n' \
      "$([ "$DETECTED_INTEL_IGPU" = 1 ] && echo yes || echo no)" \
      "$([ "$DETECTED_AMD_IGPU" = 1 ] && echo yes || echo no)"
    [ -n "$DETECTED_NVIDIA_BUS_ID" ] && printf 'NVIDIA:    %s\n' "$DETECTED_NVIDIA_BUS_ID"
    [ -n "$DETECTED_INTEL_BUS_ID" ] && printf 'Intel GPU: %s\n' "$DETECTED_INTEL_BUS_ID"
    [ -n "$DETECTED_AMD_BUS_ID" ] && printf 'AMD GPU:   %s\n' "$DETECTED_AMD_BUS_ID"
    printf 'Profile:   %s\n' "$DETECTED_PROFILE"
    ;;
  "")
    print_detection
    ;;
  *)
    echo "usage: detect-hardware.sh [--human]" >&2
    exit 2
    ;;
esac
