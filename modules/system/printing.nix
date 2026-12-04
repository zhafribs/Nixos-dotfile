# Printing and scanning: Brother MFC-J3540DW.
#
# Printing uses Brother's official driver (HBP, 300 dpi "Fine") instead of the
# driverless IPP queue, which rasterizes at 200 dpi and makes text look poor.
# Scanning uses the brscan5 network backend for the PC and brscan-skey for the
# printer's own Scan button.
{
  config,
  lib,
  pkgs,
  ...
}: let
  brotherDriver = pkgs.callPackage ../../pkgs/cups-brother-mfcj3540dw {};
  brscanSkey = pkgs.callPackage ../../pkgs/brscan-skey {};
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

    hardware.sane = {
      enable = true;
      brscan5 = {
        enable = true;
        netDevices.mfcj3540dw = {
          model = "MFC-J3540DW";
          ip = "192.168.1.206";
        };
      };
      extraBackends = [pkgs.sane-airscan];
    };

    environment.systemPackages = [
      pkgs.simple-scan
      pkgs.brscan5
      brscanSkey
    ];

    # brscan-skey's scripts use /etc/opt/... for their per-mode config.
    environment.etc."opt/brother/scanner/brscan-skey".source = "${brscanSkey}/opt/brother/scanner/brscan-skey";

    # The daemon and scripts hardcode /opt/brother/scanner/brscan-skey.
    # brscan-skey also reads the brscan5 device list from the brscan5 tree.
    system.activationScripts.brother-scanner = ''
      mkdir -p /opt/brother/scanner
      ln -sfn ${brscanSkey}/opt/brother/scanner/brscan-skey /opt/brother/scanner/brscan-skey
      mkdir -p /opt/brother/scanner/brscan5/brsanenetdevice
      ln -sfn /etc/opt/brother/scanner/brscan5/models /opt/brother/scanner/brscan5/models
      ln -sfn /etc/opt/brother/scanner/brscan5/brscan5.ini /opt/brother/scanner/brscan5/brscan5.ini
      ln -sfn /etc/opt/brother/scanner/brscan5/brsanenetdevice.cfg \
        /opt/brother/scanner/brscan5/brsanenetdevice/brsanenetdevice.cfg
    '';

    # Brother network scanning: inbound scan requests and scan data.
    networking.firewall.allowedUDPPorts = [54925];
    networking.firewall.allowedTCPPorts = [54921];

    # "Scan to FTP/Network" from the printer writes to an SMB share.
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
          path = "/var/lib/scan";
          "guest ok" = "yes";
          "read only" = "no";
          "force user" = config.my.username;
          "create mask" = "0666";
          "directory mask" = "0777";
        };
      };
    };

    systemd.tmpfiles.rules = [
      "d /var/lib/scan 0777 ${config.my.username} users - -"
    ];

    networking.firewall.extraCommands = ''
      iptables -A nixos-fw -p tcp -s 192.168.1.206 --dport 445 -j nixos-fw-accept
      iptables -A nixos-fw -p tcp -s 192.168.1.206 --dport 139 -j nixos-fw-accept
      iptables -A nixos-fw -p udp -s 192.168.1.206 --dport 137 -j nixos-fw-accept
      iptables -A nixos-fw -p udp -s 192.168.1.206 --dport 138 -j nixos-fw-accept
    '';

    # Printer-initiated scanning ("Scan to File/Image" on the panel).
    systemd.user.services.brscan-skey = {
      description = "Brother scan-key-tool";
      wantedBy = ["default.target"];
      serviceConfig = {
        Type = "forking";
        ExecStart = "${brscanSkey}/bin/brscan-skey";
        ExecStop = "${brscanSkey}/bin/brscan-skey --terminate";
        Restart = "on-failure";
        RestartSec = 5;
      };
    };

    users.groups.scanner = {};
  };
}
