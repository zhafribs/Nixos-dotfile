# Machine-independent base: boot, Nix, networking, locale, users, CLI tools.
#
# Everything CPU/GPU-specific lives in modules/hardware.nix and the profile
# chosen by the host (hosts/<name>/profile.nix -> profiles/<cpu>-<gpu>.nix).
{
  config,
  lib,
  pkgs,
  artcraft,
  proton-drive,
  local,
  ...
}: let
  cfg = config.my;
in {
  options.my = {
    username = lib.mkOption {
      type = lib.types.str;
      default = local.username;
      description = "Primary user account name.";
    };

    userDescription = lib.mkOption {
      type = lib.types.str;
      default = local.fullName;
      description = "GECOS / full name for the primary user.";
    };

    timeZone = lib.mkOption {
      type = lib.types.str;
      default = local.timeZone;
    };

    keyboardLayout = lib.mkOption {
      type = lib.types.str;
      default = local.keyboardLayout;
    };

    kernel = lib.mkOption {
      type = lib.types.enum [
        "default"
        "latest"
        "zen"
      ];
      default = "default";
      description = ''
        "default" uses the NixOS LTS kernel (recommended with out-of-tree
        drivers such as NVIDIA). "latest" uses the newest kernel. "zen" uses
        the Zen desktop/gaming kernel.
      '';
    };

    boot = {
      loader = lib.mkOption {
        type = lib.types.enum [
          "limine"
          "systemd-boot"
          "grub"
        ];
        default = "limine";
        description = ''
          Bootloader. Limine is the default; systemd-boot and GRUB remain
          selectable per host.
        '';
      };
      efi = lib.mkOption {
        type = lib.types.bool;
        default = true;
      };
      device = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Disk for GRUB/Limine when booting in BIOS mode, e.g. /dev/sda.";
      };
    };
  };

  config = {
    boot.kernelPackages =
      if cfg.kernel == "zen"
      then pkgs.linuxPackages_zen
      else if cfg.kernel == "latest"
      then pkgs.linuxPackages_latest
      else pkgs.linuxPackages;

    boot.loader.systemd-boot.enable = cfg.boot.loader == "systemd-boot";
    boot.loader.systemd-boot.configurationLimit = 10;
    boot.loader.efi.canTouchEfiVariables = cfg.boot.efi;

    boot.loader.limine = lib.mkIf (cfg.boot.loader == "limine") {
      enable = true;
      efiSupport = cfg.boot.efi;
      biosSupport = !cfg.boot.efi;
      biosDevice = lib.mkIf (!cfg.boot.efi && cfg.boot.device != null) cfg.boot.device;
      maxGenerations = 10;

      # Editing a boot entry would allow init=/bin/sh; keep it off.
      enableEditor = false;

      # Scan every ESP on every attached disk and append entries for other
      # OSes (Windows, CachyOS/other Limine, systemd-boot, GRUB, rEFInd, UKIs).
      # Runs as root during the rebuild, so it uses the same sudo prompt.
      extraInstallCommands = ''
        PATH=${pkgs.util-linux}/bin:${pkgs.python3}/bin:$PATH \
          ${pkgs.python3}/bin/python3 ${../scripts/detect-boot-entries.py} \
          /boot/limine/limine.conf || true
      '';
    };

    boot.loader.grub.enable = cfg.boot.loader == "grub";
    boot.loader.grub.efiSupport = cfg.boot.efi;
    boot.loader.grub.device = lib.mkIf (!cfg.boot.efi) cfg.boot.device;

    networking.networkmanager.enable = true;

    # Hardware and networking services.
    services.fprintd.enable = true;
    services.hardware.bolt.enable = true;
    services.udisks2.enable = true;

    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };
    services.resolved.enable = true;

    # App secrets / libsecret (Chromium, Electron, SSH askpass).
    services.gnome.gnome-keyring.enable = true;
    programs.seahorse.enable = true;

    # Flatpak runtime for apps that are not packaged in nixpkgs.
    services.flatpak.enable = true;

    services.openssh = {
      enable = true;
      openFirewall = true;
      settings = {
        PasswordAuthentication = false;
        PermitRootLogin = "no";
        AllowUsers = [cfg.username];
      };
    };

    services.tailscale = {
      enable = true;
      openFirewall = true;
    };

    # LocalSend discovery/transfer (TCP + UDP, including multicast).
    networking.firewall.allowedTCPPorts = [53317];
    networking.firewall.allowedUDPPorts = [53317];

    time.timeZone = cfg.timeZone;

    i18n.defaultLocale = "en_US.UTF-8";
    i18n.extraLocaleSettings = {
      LC_ADDRESS = "ms_MY.UTF-8";
      LC_IDENTIFICATION = "ms_MY.UTF-8";
      LC_MEASUREMENT = "ms_MY.UTF-8";
      LC_MONETARY = "ms_MY.UTF-8";
      LC_NAME = "ms_MY.UTF-8";
      LC_NUMERIC = "ms_MY.UTF-8";
      LC_PAPER = "ms_MY.UTF-8";
      LC_TELEPHONE = "ms_MY.UTF-8";
      LC_TIME = "ms_MY.UTF-8";
    };

    nixpkgs.config.allowUnfree = true;

    nixpkgs.overlays = [
      artcraft.overlays.default
      proton-drive.overlays.default

      (final: prev: {
        # localsend 1.18.0: the generated wrapper quotes the zlib path inside
        # LD_LIBRARY_PATH, so libz.so.1 is not found and the app never starts.
        # Wrap the wrapper with a correct library path in front.
        localsend = final.symlinkJoin {
          name = "localsend-${prev.localsend.version}";
          paths = [prev.localsend];
          nativeBuildInputs = [final.makeWrapper];
          postBuild = ''
            wrapProgram $out/bin/localsend_app \
              --prefix LD_LIBRARY_PATH : "${final.zlib}/lib"
          '';
        };
      })
    ];

    nix.settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      auto-optimise-store = true;
      trusted-users = [
        "root"
        cfg.username
      ];

      # Prebuilt Noctalia shell binaries (see flake.nix).
      extra-substituters = ["https://noctalia.cachix.org"];
      extra-trusted-public-keys = [
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      ];
    };

    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };

    users.users.${cfg.username} = {
      isNormalUser = true;
      description = cfg.userDescription;
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
      shell = pkgs.fish;
    };

    programs.fish.enable = true;

    programs.firefox.enable = true;

    environment.systemPackages = with pkgs; [
      opencode
      git
      gh
      nodejs_22
      python3
      uv
      pnpm
      glib
      dconf
      pciutils
      usbutils
      lm_sensors
      nvtopPackages.full
      curl
      wget
      unzip
      file
      btop
      gitleaks
    ];
  };
}
