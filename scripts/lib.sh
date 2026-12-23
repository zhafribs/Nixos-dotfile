# Shared helpers for activate.sh / new-host.sh / detect-hardware.sh.
#
# Source this file, then call detect_hardware. It fills DETECTED_* variables.
# No side effects happen at source time.

# --------------------------------------------------------------- helpers ----

nix_bool() {
  if [ "${1:-0}" = "1" ]; then echo true; else echo false; fi
}

nix_str() {
  if [ -n "${1:-}" ]; then printf '"%s"' "$1"; else echo null; fi
}

valid_username() {
  local name="${1:-}"
  [[ $name =~ ^[A-Za-z_][A-Za-z0-9_-]{0,31}$ ]] || return 1
  case "$name" in
    root | nobody | greeter | daemon | bin | sys | sync | games | man | lp | mail | news | uucp | proxy | www-data | backup | list | irc)
      return 1
      ;;
  esac
  return 0
}

valid_hostname() {
  [[ "${1:-}" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]]
}

valid_full_name() {
  local name="${1:-}"
  [ -n "$name" ] || return 1
  case "$name" in
    *\"* | *\\* | *'$'* | *$'\n'* | *$'\t'*) return 1 ;;
  esac
  return 0
}

valid_git_email() {
  local email="${1:-}"
  [ -z "$email" ] && return 0
  case "$email" in
    *[[:space:]]* | *\"* | *\\* | *'$'* | *@*@* | @* | *@) return 1 ;;
  esac
  [[ "$email" == *@* ]]
}

cpu_vendor() {
  local vendor
  vendor=$(awk -F: '/^vendor_id/ { gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2; exit }' \
    /proc/cpuinfo 2>/dev/null || true)

  case "$vendor" in
    GenuineIntel) echo intel ;;
    AuthenticAMD) echo amd ;;
    *) echo intel ;;
  esac
}

is_laptop() {
  local chassis=""
  if [ -r /sys/class/dmi/id/chassis_type ]; then
    chassis=$(cat /sys/class/dmi/id/chassis_type 2>/dev/null || true)
  fi

  # 8 = portable, 9 = laptop, 10 = notebook, 14 = sub-notebook,
  # 30 = tablet, 31 = convertible, 32 = detachable.
  case "$chassis" in
    8 | 9 | 10 | 14 | 30 | 31 | 32) return 0 ;;
  esac

  # A battery is a very reliable second signal for laptops.
  compgen -G '/sys/class/power_supply/BAT*' >/dev/null 2>&1
}

# sysfs BDF (0000:01:00.0) -> nixos-hardware bus id (PCI:1:0:0)
to_pci_id() {
  local bdf="${1:-}"
  case "$bdf" in
    *:*:*.*) ;;
    *) return 1 ;;
  esac

  bdf="${bdf#*:}" # drop the PCI domain
  local bus="${bdf%%:*}"
  local rest="${bdf#*:}"
  local dev="${rest%%.*}"
  local func="${rest##*.}"

  printf 'PCI:%d:%d:%s' "$((16#$bus))" "$((16#$dev))" "$func"
}

# Move a /sys/class/dmi file to a shell-safe single line.
dmi_value() {
  if [ -r "/sys/class/dmi/id/$1" ]; then
    tr -d '\0' <"/sys/class/dmi/id/$1" 2>/dev/null | head -1
  fi
}

# ------------------------------------------------------------------ GPUs ----

nvidia_generation() {
  # Manual override wins: NVIDIA_GENERATION=pascal bash activate.sh
  if [ -n "${NVIDIA_GENERATION:-}" ]; then
    echo "$NVIDIA_GENERATION"
    return
  fi

  local line=""
  if command -v lspci >/dev/null 2>&1; then
    line=$(lspci -nn 2>/dev/null | grep -Ei 'vga|3d|display' | grep -i 'nvidia' | head -1 || true)
  fi

  if [ -z "$line" ]; then
    echo auto
    return
  fi

  shopt -s nocasematch
  case "$line" in
    # Blackwell (RTX 50xx, RTX PRO Blackwell, B100/B200)
    *"RTX 50"* | *"RTX PRO 60"* | *"B100"* | *"B200"* | *"GB200"* | *"GB10"*)
      echo blackwell
      ;;
    # Ada Lovelace (RTX 40xx, RTX 40xx Ada workstation, L4/L40)
    *"RTX 40"* | *"RTX 6000 Ada"* | *"RTX 5000 Ada"* | *"RTX 4500 Ada"* | *"RTX 4000 Ada"* | *"L40"* | *"L4"*)
      echo ada-lovelace
      ;;
    # Ampere (RTX 30xx, A-series)
    *"RTX 30"* | *"A100"* | *"A10"* | *"A16"* | *"A30"* | *"A40"* | *"A2"* | *"A2000"* | *"A3000"* | *"A4000"* | *"A5000"* | *"A6000"*)
      echo ampere
      ;;
    # Volta
    *"V100"* | *"TITAN V"* | *"GV100"*)
      echo volta
      ;;
    # Turing (RTX 20xx, GTX 16xx, T-series)
    *"RTX 20"* | *"GTX 16"* | *"T400"* | *"T600"* | *"T1000"* | *"QUADRO T"* | *"TESLA T"*)
      echo turing
      ;;
    # Pascal (GTX 10xx, some MX, P-series)
    *"GTX 10"* | *"GT 10"* | *"MX1"* | *"MX2"* | *"MX3"* | *"P400"* | *"P600"* | *"P40"* | *"P100"* | *"P2000"* | *"P3000"* | *"P4000"* | *"P5000"* | *"P6000"* | *"QUADRO P"* | *"TESLA P"* | *"940MX"* | *"MX150"*)
      echo pascal
      ;;
    # Maxwell (GTX 9xx and the GTX 750/750 Ti)
    *"GTX 9"* | *"GTX 75"* | *"GTX 745"* | *"QUADRO M"* | *"TESLA M"*)
      echo maxwell
      ;;
    # Kepler (GTX 6xx/7xx, K-series)
    *"GTX 6"* | *"GTX 7"* | *"GT 6"* | *"GT 7"* | *"QUADRO K"* | *"TESLA K"*)
      echo kepler
      ;;
    # Fermi (GTX 4xx/5xx)
    *"GTX 4"* | *"GTX 5"* | *"GT 4"* | *"GT 5"*)
      echo fermi
      ;;
    *)
      echo auto
      ;;
  esac
  shopt -u nocasematch
}

detect_gpus() {
  DETECTED_INTEL_IGPU=0
  DETECTED_AMD_IGPU=0
  DETECTED_NVIDIA_IGPU=0
  local intel_bdf="" amd_bdf="" nvidia_bdf=""

  if command -v lspci >/dev/null 2>&1; then
    local line bdf
    while IFS= read -r line; do
      bdf="${line%% *}"
      case "$line" in
        *"[10de:"*)
          DETECTED_NVIDIA_IGPU=1
          [ -n "$nvidia_bdf" ] || nvidia_bdf="$bdf"
          ;;
        *"[1002:"*)
          DETECTED_AMD_IGPU=1
          [ -n "$amd_bdf" ] || amd_bdf="$bdf"
          ;;
        *"[8086:"*)
          DETECTED_INTEL_IGPU=1
          [ -n "$intel_bdf" ] || intel_bdf="$bdf"
          ;;
      esac
    done < <(lspci -D -nn 2>/dev/null | grep -Ei 'vga|3d|display' || true)
  fi

  # Fallback for systems where pciutils is not installed yet.
  if [ "$DETECTED_INTEL_IGPU" = 0 ] && [ "$DETECTED_AMD_IGPU" = 0 ] && [ "$DETECTED_NVIDIA_IGPU" = 0 ]; then
    local dev vendor class bdf
    for dev in /sys/bus/pci/devices/*; do
      [ -r "$dev/class" ] || continue
      class=$(cat "$dev/class" 2>/dev/null || true)
      case "$class" in 0x03*) ;; *) continue ;; esac
      vendor=$(cat "$dev/vendor" 2>/dev/null || true)
      bdf=$(basename "$dev")
      case "$vendor" in
        0x8086)
          DETECTED_INTEL_IGPU=1
          [ -n "$intel_bdf" ] || intel_bdf="$bdf"
          ;;
        0x1002)
          DETECTED_AMD_IGPU=1
          [ -n "$amd_bdf" ] || amd_bdf="$bdf"
          ;;
        0x10de)
          DETECTED_NVIDIA_IGPU=1
          [ -n "$nvidia_bdf" ] || nvidia_bdf="$bdf"
          ;;
      esac
    done
  fi

  # Discrete GPU priority: NVIDIA > AMD > Intel > none.
  if [ "$DETECTED_NVIDIA_IGPU" = 1 ]; then
    DETECTED_GPU=nvidia
  elif [ "$DETECTED_AMD_IGPU" = 1 ]; then
    DETECTED_GPU=amd
  elif [ "$DETECTED_INTEL_IGPU" = 1 ]; then
    DETECTED_GPU=intel
  else
    DETECTED_GPU=none
  fi

  DETECTED_NVIDIA_BUS_ID=$(to_pci_id "$nvidia_bdf" 2>/dev/null || true)
  DETECTED_INTEL_BUS_ID=$(to_pci_id "$intel_bdf" 2>/dev/null || true)
  DETECTED_AMD_BUS_ID=$(to_pci_id "$amd_bdf" 2>/dev/null || true)
  DETECTED_NVIDIA_GENERATION=$(nvidia_generation)
}

# -------------------------------------------------------------- detection ----

detect_hardware() {
  case "${NVIDIA_GENERATION:-}" in
    "" | auto | fermi | kepler | maxwell | pascal | volta | turing | ampere | ada-lovelace | blackwell) ;;
    *)
      echo "error: invalid NVIDIA_GENERATION '$NVIDIA_GENERATION'" >&2
      echo "       valid: auto fermi kepler maxwell pascal volta turing ampere ada-lovelace blackwell" >&2
      return 1
      ;;
  esac

  DETECTED_CPU=$(cpu_vendor)
  # Static hostname, not the running one: the kernel name stays stale until
  # the reboot that applies a hostname change.
  DETECTED_HOSTNAME=$(hostnamectl --static 2>/dev/null || hostname 2>/dev/null || echo nixos)
  DETECTED_PRODUCT=$(dmi_value product_name)
  [ -n "$DETECTED_PRODUCT" ] || DETECTED_PRODUCT=$(dmi_value sys_vendor)

  if is_laptop; then
    DETECTED_FORM_FACTOR=laptop
  else
    DETECTED_FORM_FACTOR=desktop
  fi

  detect_gpus

  if [ "$DETECTED_GPU" = "none" ]; then
    DETECTED_PROFILE="$DETECTED_CPU-none"
  else
    DETECTED_PROFILE="$DETECTED_CPU-$DETECTED_GPU"
    if [ "$DETECTED_FORM_FACTOR" = "laptop" ]; then
      DETECTED_PROFILE="$DETECTED_PROFILE-laptop"
    fi
  fi
}

print_detection() {
  cat <<EOF
DETECTED_CPU=$DETECTED_CPU
DETECTED_GPU=$DETECTED_GPU
DETECTED_FORM_FACTOR=$DETECTED_FORM_FACTOR
DETECTED_PROFILE=$DETECTED_PROFILE
DETECTED_INTEL_IGPU=$DETECTED_INTEL_IGPU
DETECTED_AMD_IGPU=$DETECTED_AMD_IGPU
DETECTED_NVIDIA_IGPU=$DETECTED_NVIDIA_IGPU
DETECTED_NVIDIA_GENERATION=$DETECTED_NVIDIA_GENERATION
DETECTED_NVIDIA_BUS_ID=$DETECTED_NVIDIA_BUS_ID
DETECTED_INTEL_BUS_ID=$DETECTED_INTEL_BUS_ID
DETECTED_AMD_BUS_ID=$DETECTED_AMD_BUS_ID
DETECTED_HOSTNAME=$DETECTED_HOSTNAME
DETECTED_PRODUCT=$DETECTED_PRODUCT
EOF
}

# ---------------------------------------------------------------- hosts ----

# Extract fileSystems."<mount>".device UUID from a generated hardware file.
extract_fs_uuid() {
  local hw="$1" mountpoint="$2"
  awk -v mp="$mountpoint" '
    index($0, "fileSystems.\"" mp "\"") { found = 1; next }
    found && /device[[:space:]]*=/ {
      if (match($0, /by-uuid\/[A-Za-z0-9-]+/)) {
        print substr($0, RSTART + 8, RLENGTH - 8)
        exit
      }
    }
    found && /};/ { exit }
  ' "$hw" 2>/dev/null
}

current_fs_uuid() {
  local mountpoint="$1" uuid="" source=""
  uuid=$(findmnt -no UUID "$mountpoint" 2>/dev/null | head -1 || true)
  if [ -z "$uuid" ]; then
    source=$(findmnt -no SOURCE "$mountpoint" 2>/dev/null | head -1 || true)
    if [ -n "$source" ]; then
      uuid=$(blkid -s UUID -o value "$source" 2>/dev/null || true)
    fi
  fi
  printf '%s' "$uuid"
}

# 0 = same machine, 1 = different machine, 2 = cannot tell (legacy host).
host_matches_machine() {
  local dir="$1"
  local hw="$dir/hardware-configuration.nix"
  [ -f "$hw" ] || return 2

  local host_root current_root host_boot current_boot
  host_root=$(extract_fs_uuid "$hw" "/")
  current_root=$(current_fs_uuid "/")

  if [ -n "$host_root" ] && [ -n "$current_root" ]; then
    [ "$host_root" = "$current_root" ] || return 1
  else
    return 2
  fi

  host_boot=$(extract_fs_uuid "$hw" "/boot")
  current_boot=$(current_fs_uuid "/boot")
  if [ -n "$host_boot" ] && [ -n "$current_boot" ]; then
    [ "$host_boot" = "$current_boot" ] || return 1
  fi

  return 0
}

host_profile() {
  local dir="$1"
  local file="$dir/profile.nix"
  [ -f "$file" ] || file="$dir/default.nix"
  [ -f "$file" ] || return 1
  sed -n 's|.*profiles/\([A-Za-z0-9._-]*\)\.nix.*|\1|p' "$file" | head -1
}

write_profile_nix() {
  local dir="$1" profile="$2"
  mkdir -p "$dir"

  local body
  body="    intelIgpu = $(nix_bool "${DETECTED_INTEL_IGPU:-0}");
    amdIgpu = $(nix_bool "${DETECTED_AMD_IGPU:-0}");"

  case "$profile" in
    *nvidia*)
      body="${body}

    nvidia = {
      generation = \"${DETECTED_NVIDIA_GENERATION:-auto}\";
      nvidiaBusId = $(nix_str "${DETECTED_NVIDIA_BUS_ID:-}");
      intelBusId = $(if [ "${DETECTED_INTEL_IGPU:-0}" = 1 ]; then nix_str "${DETECTED_INTEL_BUS_ID:-}"; else echo null; fi);
      amdBusId = $(if [ "${DETECTED_AMD_IGPU:-0}" = 1 ]; then nix_str "${DETECTED_AMD_BUS_ID:-}"; else echo null; fi);
    };"
      ;;
  esac

  cat >"$dir/profile.nix" <<EOF
# Generated by ~/nixos-btw/activate.sh for ${DETECTED_PRODUCT:-unknown} (${DETECTED_HOSTNAME:-unknown}).
# Safe to regenerate; local edits here are overwritten.
{...}: {
  imports = [../../profiles/${profile}.nix];

  my.hardware = {
${body}
  };
}
EOF
}

replace_local_field() {
  local file="$1" field="$2" value="$3"
  local tmp line found=0 re
  re="^([[:space:]]*${field}[[:space:]]*=[[:space:]]*)\"[^\"]*\";(.*)$"
  tmp=$(mktemp)
  while IFS= read -r line || [ -n "$line" ]; do
    if [[ "$line" =~ $re ]]; then
      printf '%s"%s";%s\n' "${BASH_REMATCH[1]}" "$value" "${BASH_REMATCH[2]}" >>"$tmp"
      found=$((found + 1))
    else
      printf '%s\n' "$line" >>"$tmp"
    fi
  done <"$file"
  if [ "$found" -ne 1 ]; then
    rm -f "$tmp"
    return 1
  fi
  cat "$tmp" >"$file" || {
    rm -f "$tmp"
    return 1
  }
  rm -f "$tmp"
}

set_local_identity() {
  local repo="$1" username="$2" full_name="$3" git_email="$4"
  local file="$repo/local.nix" field
  valid_username "$username" || return 1
  valid_full_name "$full_name" || return 1
  valid_git_email "$git_email" || return 1
  [ -f "$file" ] || return 1
  for field in username fullName gitUserName gitEmail; do
    grep -qE "^[[:space:]]*${field}[[:space:]]*=" "$file" || return 1
  done
  replace_local_field "$file" username "$username" || return 1
  replace_local_field "$file" fullName "$full_name" || return 1
  replace_local_field "$file" gitUserName "$full_name" || return 1
  replace_local_field "$file" gitEmail "$git_email"
}

set_local_username() {
  local repo="$1" username="$2"
  local file="$repo/local.nix"
  valid_username "$username" || return 1
  [ -f "$file" ] || return 1
  replace_local_field "$file" username "$username"
}

write_host_default() {
  local dir="$1" host="$2"
  [ -f "$dir/default.nix" ] && return 0

  local hostname="${MY_HOSTNAME:-$host}"
  if ! valid_hostname "$hostname"; then
    echo "error: invalid hostname '$hostname' (letters, numbers or -; max 63)" >&2
    return 1
  fi

  local gaming=true
  [ "${DETECTED_GPU:-none}" = none ] && gaming=false

  cat >"$dir/default.nix" <<EOF
# Host "$host" — ${DETECTED_CPU:-unknown} CPU + ${DETECTED_GPU:-unknown} GPU (${DETECTED_FORM_FACTOR:-desktop}).
# Generated by activate.sh. Edit freely; profile.nix is regenerated instead.
{...}: {
  imports = [
    ./hardware-configuration.nix
    ./profile.nix
  ];

  networking.hostName = "${hostname}";
  system.stateVersion = "26.11";

  my = {
    gaming.enable = $gaming;
    boot.secureBoot = $(nix_bool "${MY_SECURE_BOOT:-0}");
  };
}
EOF
}

format_generated_host() {
  local repo="$1" dir="$2"
  local files=(
    "$dir/hardware-configuration.nix"
    "$dir/profile.nix"
  )
  [ -f "$dir/default.nix" ] && files+=("$dir/default.nix")
  (cd "$repo" && NIX_CONFIG="experimental-features = nix-command flakes" \
    nix fmt -- "${files[@]}")
}

generate_hardware_config() {
  local dir="$1" force="${2:-0}"
  local hw="$dir/hardware-configuration.nix"

  if [ -f "$hw" ] && [ "$force" != "1" ]; then
    return 0
  fi

  mkdir -p "$dir"
  echo "Generating $hw ..."

  local tmp
  tmp=$(mktemp)
  local args=(--show-hardware-config)
  if [ -n "${NIXOS_ROOT:-}" ]; then
    args=(--root "$NIXOS_ROOT" --show-hardware-config)
  fi
  if ! sudo nixos-generate-config "${args[@]}" >"$tmp"; then
    rm -f "$tmp"
    echo "Could not generate hardware-configuration.nix." >&2
    return 1
  fi

  # nixos-generate-config emits a world-readable ESP; match repo hardening.
  sed -i \
    -e 's/fmask=0022/fmask=0077/g' \
    -e 's/dmask=0022/dmask=0077/g' \
    "$tmp"

  if [ -f "$hw" ]; then
    cp "$hw" "$hw.bak-$(date +%Y%m%d-%H%M%S)"
  fi
  mv "$tmp" "$hw"
  chmod 644 "$hw"
}

# ------------------------------------------------------- stale home links ----

# True when $1 is a Home Manager link left by an older layout: a directory
# symlink that points *directly* into this repo (Home Manager would write
# *inside* it, replacing repo files with store links and looping them), or a
# dangling store link from a previous generation. Current links go through
# /nix/store/...-hm_* and also resolve into the repo via mkOutOfStoreSymlink,
# so judge the immediate target, not the resolved path.
is_stale_hm_link() {
  local path="$1"
  [ -L "$path" ] || return 1

  if [ -e "$path" ]; then
    # Working link: only a directory link straight into the repo is dangerous.
    [ -d "$path" ] || return 1
    case "$(readlink "$path" 2>/dev/null)" in
      "$REPO"/*) return 0 ;;
    esac
    return 1
  fi

  # Dangling link left by an older generation.
  case "$(readlink "$path" 2>/dev/null)" in
    "$REPO"/* | /nix/store/*) return 0 ;;
  esac
  return 1
}

# Drop stale ~/.config links before activation. Home Manager recreates every
# link it manages, so removing them loses nothing; keeping them is what lets a
# config-layout change clobber the repo.
clean_stale_config_links() {
  local path name
  for path in "$HOME"/.config/*; do
    name=${path##*/}
    case "$name" in
      MangoHud | btop | fastfetch | gtk-3.0 | gtk-4.0 | kdeglobals | kitty | mimeapps.list | niri | noctalia | opencode | qt6ct | umbriel | xsettingsd) ;;
      *) continue ;;
    esac
    if is_stale_hm_link "$path"; then
      echo "Removing stale config link: ${path#"$HOME"/} -> $(readlink "$path")"
      rm -f "$path"
    fi
  done
}

# --------------------------------------------------------------- secrets ----
# Portable tokens live on the Ventoy stick, outside this public repo, in
# "Nixos Files/secrets/". Nothing secret is ever committed.

ventoy_dir() {
  local dir
  for dir in "${VENTOY_DIR:-}" /run/media/*/Ventoy/"Nixos Files"; do
    [ -d "$dir" ] || continue
    printf '%s\n' "$dir"
    return 0
  done
  return 1
}

# restore_secrets [DEST] (default: ~/.config/secrets)
# Copy the stick's secrets into place when they are missing; never overwrite
# existing tokens, except opencode-auth.json which refreshes when it changes.
restore_secrets() {
  local dest="${1:-$HOME/.config/secrets}"
  local src_dir name src
  src_dir=$(ventoy_dir) || return 0
  for name in github_token tailscale_authkey opencode-auth.json opencode-go-usage; do
    src="$src_dir/secrets/$name"
    [ -f "$src" ] || continue
    if [ -e "$dest/$name" ]; then
      [ "$name" = opencode-auth.json ] || continue
      cmp -s "$src" "$dest/$name" && continue
    fi
    install -d -m700 "$dest"
    install -m600 "$src" "$dest/$name"
    echo "Restored $name from $src_dir/secrets"
  done
}
