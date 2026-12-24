# Networking, remote access, and TCP tuning.
{
  config,
  lib,
  pkgs,
  ...
}: {
  config = {
    networking.networkmanager.enable = true;

    # Measured at ~6 s per boot and gates nothing: the greeter and session
    # come up fine while the network connects in the background.
    systemd.services.NetworkManager-wait-online.enable = false;

    # BBR + fq for lower latency and better throughput.
    boot.kernelModules = ["tcp_bbr"];
    boot.kernel.sysctl = {
      "net.ipv4.tcp_congestion_control" = "bbr";
      "net.core.default_qdisc" = "fq";
    };

    # Cloudflare primary, Google backup. Domains "~." overrides DHCP DNS for
    # normal queries while Tailscale's more specific MagicDNS domains still
    # route to tailscale0. Opportunistic DoT keeps Tailscale's plain 100.100.100.100
    # resolver working while Cloudflare/Google use TLS.
    services.resolved = {
      enable = true;
      settings.Resolve = {
        DNS = [
          "1.1.1.1#one.one.one.one"
          "1.0.0.1#one.one.one.one"
          "8.8.8.8#dns.google"
          "8.8.4.4#dns.google"
        ];
        FallbackDNS = ["8.8.8.8#dns.google" "8.8.4.4#dns.google"];
        Domains = ["~."];
        DNSOverTLS = "opportunistic";
        LLMNR = false;
      };
    };

    # Remote shell is Tailscale SSH only; no OpenSSH server on LAN.
    services.tailscale = {
      enable = true;
      openFirewall = true;
      # Log in non-interactively from the key restored off the Ventoy stick.
      # Reusable keys are valid for at most 90 days; disable key expiry per
      # device in the Tailscale admin console for a node that never re-auths.
      authKeyFile = "/home/${config.my.username}/.config/secrets/tailscale_authkey";
      extraUpFlags = ["--ssh"];
    };

    systemd.services.tailscaled-autoconnect = {
      # A missing key means use the documented manual `tailscale up --ssh`.
      unitConfig.ConditionPathExists = config.services.tailscale.authKeyFile;
      serviceConfig = {
        Restart = "on-failure";
        RestartSec = "5";
      };

      # Track nixpkgs#572160: this duplicates the upstream state loop until
      # file:-based auth keys land there, keeping reusable keys out of argv.
      script = lib.mkForce (
        let
          cfg = config.services.tailscale;
          paramToString = v:
            if builtins.isBool v
            then lib.boolToString v
            else toString v;
          params = lib.pipe cfg.authKeyParameters [
            (lib.filterAttrs (_: v: v != null))
            (lib.mapAttrsToList (k: v: "${k}=${paramToString v}"))
            (builtins.concatStringsSep "&")
            (params:
              if params != ""
              then "?${params}"
              else "")
          ];
        in ''
          getState() {
            tailscale status --json --peers=false | jq -r '.BackendState' || true
          }

          lastState=""
          while true; do
            state="$(getState)"
            if [[ -z "$state" || "$state" == "null" ]]; then
              sleep .5
              continue
            fi
            if [[ "$state" != "$lastState" ]]; then
              # https://github.com/tailscale/tailscale/blob/v1.72.1/ipn/backend.go#L24-L32
              case "$state" in
                NeedsLogin|NeedsMachineAuth|Stopped)
                  echo "Server needs authentication, sending auth key"
                  authKeyFile=${lib.escapeShellArg cfg.authKeyFile}
                  ${lib.optionalString (params != "") ''
            [ -z "''${authKeyFileWithParams:-}" ] || rm -f "$authKeyFileWithParams"
            authKeyFileWithParams="$(mktemp)"
            trap 'rm -f "$authKeyFileWithParams"' EXIT
            printf '%s' "$(cat "$authKeyFile")${params}" >"$authKeyFileWithParams"
            authKeyFile="$authKeyFileWithParams"
          ''}
                  if ! tailscale up --auth-key "file:$authKeyFile" ${lib.escapeShellArgs cfg.extraUpFlags}; then
                    echo "tailscale up failed; retrying"
                    lastState=""
                    sleep 5
                    continue
                  fi
                  ;;
                Running)
                  echo "Tailscale is running"
                  systemd-notify --ready
                  exit 0
                  ;;
                *)
                  echo "Waiting for Tailscale State = Running or systemd timeout"
                  ;;
              esac
              echo "State = $state"
              lastState="$state"
            fi
            sleep .5
          done
        ''
      );
    };

    # Tailscale 1.106 can keep reusing a dead control TCP connection after a
    # network blip; reset it once the coordination warning is active and the
    # control endpoint is reachable.
    systemd.services.tailscale-watchdog = {
      description = "Restart tailscaled when its control connection is stuck";
      path = [
        config.services.tailscale.package
        pkgs.jq
        pkgs.curl
        pkgs.systemd
      ];
      serviceConfig.Type = "oneshot";
      script = ''
        exec ${pkgs.bash}/bin/bash ${../../scripts/system/tailscale-watchdog.sh}
      '';
    };

    systemd.timers.tailscale-watchdog = {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnCalendar = "*-*-* *:*:00";
        AccuracySec = "10s";
      };
    };

    # LocalSend discovery/transfer (LAN TCP + UDP, including multicast).
    networking.firewall.allowedTCPPorts = [53317];
    networking.firewall.allowedUDPPorts = [53317];

    # PhoneBox phone panel is reachable only over Tailscale.
    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [8766];
  };
}
