# Machine-independent base: boot, Nix, networking, locale, users, CLI tools.
#
# Everything CPU/GPU-specific comes from the host file (hosts/<name>/default.nix)
# plus the matching profiles from nixos-hardware.

{ config, lib, pkgs, artcraft, ... }:

let
  cfg = config.my;
in
{
  options.my = {
    username = lib.mkOption {
      type = lib.types.str;
      default = "zhafrisbs";
      description = "Primary user account name.";
    };

    userDescription = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "GECOS / full name for the primary user.";
    };

    timeZone = lib.mkOption {
      type = lib.types.str;
      default = "Asia/Kuala_Lumpur";
    };

    keyboardLayout = lib.mkOption {
      type = lib.types.str;
      default = "us";
    };

    kernel = lib.mkOption {
      type = lib.types.enum [
        "default"
        "latest"
      ];
      default = "default";
      description = ''
        "default" uses the NixOS LTS kernel (recommended with out-of-tree
        drivers such as NVIDIA). "latest" uses the newest kernel.
      '';
    };

    boot = {
      loader = lib.mkOption {
        type = lib.types.enum [
          "systemd-boot"
          "grub"
        ];
        default = "systemd-boot";
      };
      efi = lib.mkOption {
        type = lib.types.bool;
        default = true;
      };
      device = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Disk for GRUB when booting in BIOS mode, e.g. /dev/sda.";
      };
    };
  };

  config = {
    boot.kernelPackages =
      if cfg.kernel == "latest" then pkgs.linuxPackages_latest else pkgs.linuxPackages;

    boot.loader.systemd-boot.enable = cfg.boot.loader == "systemd-boot";
    boot.loader.systemd-boot.configurationLimit = 10;
    boot.loader.efi.canTouchEfiVariables = cfg.boot.efi;

    boot.loader.grub.enable = cfg.boot.loader == "grub";
    boot.loader.grub.efiSupport = cfg.boot.efi;
    boot.loader.grub.device = lib.mkIf (!cfg.boot.efi) cfg.boot.device;

    networking.networkmanager.enable = true;

    # LocalSend discovery/transfer (TCP + UDP, including multicast).
    networking.firewall.allowedTCPPorts = [ 53317 ];
    networking.firewall.allowedUDPPorts = [ 53317 ];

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

      (final: prev: {
        # Proton Drive read fixes for files created by Proton's newer clients:
        # 1. missing xattr ModificationTime broke the whole listing (#10467);
        # 2. block signatures that the current keyring cannot verify broke
        #    every download of files uploaded since 2026-09.
        # Dropping the signature check is deliberate: the block hash is still
        # verified. Remove this once both are fixed upstream.
        rclone = prev.rclone.overrideAttrs (old: {
          postConfigure = (old.postConfigure or "") + ''
            chmod -R u+w vendor/github.com/rclone/Proton-API-Bridge
            patch -p1 < ${../pkgs/rclone-protondrive-modtime.patch}
          '';
        });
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
      extra-substituters = [ "https://noctalia.cachix.org" ];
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
        "ydotool"
      ];
      shell = pkgs.fish;
    };

    # ydotool: inject real (uinput) pointer motion so niri re-runs
    # focus-follows-mouse after a layout change (see the niri helper script).
    programs.ydotool.enable = true;

    programs.fish.enable = true;

    programs.firefox.enable = true;

    environment.systemPackages = with pkgs; [
      opencode
      git
      nodejs_22
      glib
      dconf
      rclone
      zenity
      inotify-tools
      pciutils
      usbutils
      lm_sensors
      nvtop
      curl
      wget
      unzip
      file
      btop
    ];
  };
}
