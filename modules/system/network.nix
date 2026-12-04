# Networking, remote access, and TCP tuning.
{config, ...}: {
  config = {
    networking.networkmanager.enable = true;

    # BBR + fq for lower latency and better throughput.
    boot.kernelModules = ["tcp_bbr"];
    boot.kernel.sysctl = {
      "net.ipv4.tcp_congestion_control" = "bbr";
      "net.core.default_qdisc" = "fq";
    };

    services.resolved.enable = true;

    services.openssh = {
      enable = true;
      openFirewall = true;
      settings = {
        PasswordAuthentication = false;
        PermitRootLogin = "no";
        AllowUsers = [config.my.username];
      };
    };

    services.tailscale = {
      enable = true;
      openFirewall = true;
    };

    # LocalSend discovery/transfer (TCP + UDP, including multicast).
    # 8766 is the PhoneBox phone panel (Wi-Fi pairing/control).
    networking.firewall.allowedTCPPorts = [53317 8766];
    networking.firewall.allowedUDPPorts = [53317];
  };
}
