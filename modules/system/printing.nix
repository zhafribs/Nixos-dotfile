# Printing, plus the printer's built-in "Scan to Network" SMB share.
#
# Printing uses Brother's official driver (HBP, 300 dpi "Fine") instead of the
# driverless IPP queue, which rasterizes at 200 dpi and makes text look poor.
#
# Scanning is only the printer's own Network Profile: it writes to the "Scan"
# SMB share below. There is no PC-side scanner daemon or SANE setup.
{
  config,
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
    };

    hardware.printers = {
      ensureDefaultPrinter = "Brother_MFC_J3540DW";
      ensurePrinters = [
        {
          name = "Brother_MFC_J3540DW";
          deviceUri = "socket://BRW10B1DFD5C66B.local:9100";
          model = "Brother/brother_mfcj3540dw_printer_en.ppd";
          ppdOptions = {
            PageSize = "A4";
            BRResolution = "Fine";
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
