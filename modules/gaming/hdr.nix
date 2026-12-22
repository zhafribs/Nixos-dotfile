# HDR environment for Proton/DXVK.
#
# Niri handles HDR output itself. Proton/DXVK only need the HDR env when an
# HDR display is connected, so detect it at login and export the variables
# into the user manager environment. Nvidia does not expose EDID in sysfs;
# fall back to its NV_HDR_STATIC_METADATA plane property.
{
  config,
  lib,
  pkgs,
  ...
}: let
  hdrDetect = pkgs.writeShellScriptBin "hdr-detect" ''
    #!/usr/bin/env bash
    set -euo pipefail
    quiet=false
    [[ ''${1:-} == --quiet ]] && quiet=true
    hint=""
    hdr=false

    # AMD/Intel expose the EDID blob in sysfs.
    for edid in /sys/class/drm/card*-*/edid; do
      [[ -s $edid ]] || continue
      if ${pkgs.v4l-utils}/bin/edid-decode "$edid" 2>/dev/null |
        grep -qiE 'HDR Static Metadata|SMPTE ST 2084|BT2020'; then
        hdr=true
        hint="$(basename "$(dirname "$edid")") (EDID)"
        break
      fi
    done

    # Nvidia: no sysfs EDID; this plane property is filled from the monitor's
    # HDR static metadata when an HDR display is connected.
    if [[ $hdr == false ]] && ${pkgs.drm_info}/bin/drm_info -j 2>/dev/null |
      grep -A12 '"NV_HDR_STATIC_METADATA"' | grep -qE '"raw_value": [1-9]'; then
      hdr=true
      hint="NVIDIA HDR metadata"
    fi

    if [[ $hdr == true ]]; then
      [[ $quiet == true ]] || echo "HDR: $hint"
      exit 0
    fi
    [[ $quiet == true ]] || echo "SDR: no HDR display detected"
    exit 1
  '';

  hdrEnv = pkgs.writeShellScriptBin "hdr-env" ''
    #!/usr/bin/env bash
    set -euo pipefail
    if ${hdrDetect}/bin/hdr-detect --quiet; then
      exec ${pkgs.systemd}/bin/systemctl --user set-environment \
        DXVK_HDR=1 PROTON_ENABLE_HDR=1 ENABLE_HDR_WSI=1
    else
      exec ${pkgs.systemd}/bin/systemctl --user unset-environment \
        DXVK_HDR PROTON_ENABLE_HDR ENABLE_HDR_WSI
    fi
  '';
in {
  config = lib.mkIf config.my.gaming.enable {
    environment.systemPackages = [hdrDetect];

    systemd.user.services.hdr-env = {
      description = "Set HDR environment when an HDR display is connected";
      wantedBy = ["default.target"];
      before = ["niri.service" "umbriel.service"];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${hdrEnv}/bin/hdr-env";
        RemainAfterExit = true;
      };
    };
  };
}
