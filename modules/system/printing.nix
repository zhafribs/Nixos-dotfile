# Printing, plus the printer's built-in "Scan to Network" SMB share.
#
# Printing uses Brother's official driver (HBP, 300 dpi raster) instead of the
# driverless IPP queue, which defaults to 200 dpi. The vendor filter is capped
# at 300 dpi: a 600 dpi A4 raster (4960x7014) crashes it, and its "Fine" mode
# prints too slowly, so the queue stays on "Normal".
#
# Scanning is only the printer's own Network Profile: it writes to the "Scan"
# SMB share below. There is no PC-side scanner daemon or SANE setup.
{
  config,
  lib,
  pkgs,
  ...
}: let
  brotherDriver = pkgs.callPackage ../../pkgs/cups-brother-mfcj3540dw {};
  home = config.users.users.${config.my.username}.home;
in {
  config = {
    services.printing = {
      enable = true;
      drivers = [brotherDriver];

      # cupsd checks /etc/cups and its config symlinks; the O_PATH fallback
      # in 2.4.20 makes fchown fail with EBADF. Point the daemon at the real
      # /var/lib/cups and use regular config copies, below.
      extraConf = "ServerRoot /var/lib/cups";
    };

    systemd.services.cups = {
      serviceConfig.ExecStart = lib.mkForce [
        ""
        "${pkgs.cups}/sbin/cupsd -l -c /var/lib/cups/cupsd.conf -s /var/lib/cups/cups-files.conf"
      ];

      # The NixOS preStart makes /var/lib/cups/* symlinks to the store.
      # Replace the two files cupsd ownership-checks with regular copies so
      # its fchown works; keep the rest as symlinks. Drop the copies first so
      # the module recreates the symlinks on every start.
      preStart = lib.mkMerge [
        (lib.mkBefore ''
          ${pkgs.coreutils}/bin/rm -f /var/lib/cups/cupsd.conf /var/lib/cups/cups-files.conf
        '')
        (lib.mkAfter ''
          for f in cupsd.conf cups-files.conf; do
            src=$(${pkgs.coreutils}/bin/readlink -f "/var/lib/cups/$f") || exit 1
            ${pkgs.coreutils}/bin/cp --remove-destination "$src" "/var/lib/cups/$f"
          done
        '')
      ];
    };

    hardware.printers = {
      ensureDefaultPrinter = "Brother_MFC_J3540DW_HQ";
      ensurePrinters = [
        {
          name = "Brother_MFC_J3540DW_HQ";
          # Match the CachyOS queue: IPPS through the printer's advertised
          # service instead of raw port 9100. The vendor PPD is the same.
          deviceUri = "ipps://Brother%20MFC-J3540DW._ipps._tcp.local/";
          model = "Brother/brother_mfcj3540dw_printer_en.ppd";
          ppdOptions = {
            PageSize = "A4";
            BRResolution = "Normal";
            BRMediaType = "Plain";
            BRMonoColor = "FullColor";
          };
        }
      ];
    };

    # "Scan to FTP/Network" from the printer writes to this share.
    services.samba = {
      enable = true;
      openFirewall = false;
      settings = {
        global = {
          "map to guest" = "Bad Password";
          "guest account" = "nobody";
          "server min protocol" = "SMB2";
          "ntlm auth" = "yes";
          "hosts allow" = "192.168.1.206 127.0.0.1";
          "hosts deny" = "0.0.0.0/0";
        };
        Scan = {
          path = "${home}/Scan";
          "guest ok" = "yes";
          "read only" = "no";
          "force user" = config.my.username;
          "create mask" = "0666";
          "directory mask" = "0777";
        };
        CachyOS = {
          path = "${home}/Scan";
          "guest ok" = "yes";
          "read only" = "no";
          "force user" = config.my.username;
          "create mask" = "0666";
          "directory mask" = "0777";
        };
      };
    };

    systemd.tmpfiles.rules = [
      "d ${home}/Scan 0755 ${config.my.username} users - -"
    ];

    networking.firewall.extraCommands = ''
      iptables -A nixos-fw -p tcp -s 192.168.1.206 --dport 445 -j nixos-fw-accept
      iptables -A nixos-fw -p tcp -s 192.168.1.206 --dport 139 -j nixos-fw-accept
      iptables -A nixos-fw -p udp -s 192.168.1.206 --dport 137 -j nixos-fw-accept
      iptables -A nixos-fw -p udp -s 192.168.1.206 --dport 138 -j nixos-fw-accept
    '';

    # Drop leftovers from the removed brscan-skey setup.
    system.activationScripts.brotherScannerCleanup = ''
      rm -f /opt/brother/scanner/brscan-skey
      rm -rf /opt/brother/scanner/brscan5
      rmdir /opt/brother/scanner 2>/dev/null || true
    '';
  };
}
