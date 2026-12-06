# Bootloader selection and generated boot entries.
{
  config,
  lib,
  pkgs,
  ...
}: let
  # Upstream Catppuccin theme, plus the same NixOS wallpaper Limine shows.
  splashTheme = pkgs.runCommand "catppuccin-mocha-plymouth" {nativeBuildInputs = [pkgs.imagemagick];} ''
    themeDir=$out/share/plymouth/themes/catppuccin-mocha
    mkdir -p "$themeDir"
    cp -r ${pkgs.catppuccin-plymouth.override {variant = "mocha";}}/share/plymouth/themes/catppuccin-mocha/. "$themeDir"/
    chmod -R u+w "$themeDir"
    magick ${pkgs.nixos-artwork.wallpapers.catppuccin-mocha.gnomeFilePath} -resize 1920x1080\! -strip "$themeDir/background.png"

    # NixOS snowflake in Catppuccin mauve, one full turn every 2 s.
    rm -f "$themeDir"/throbber-*.png
    for i in $(seq 0 47); do
      angle=$(awk "BEGIN { printf \"%.2f\", $i * 360 / 48 }")
      magick ${pkgs.nixos-icons}/share/icons/hicolor/512x512/apps/nix-snowflake-white.png \
        -trim +repage -resize 160x160 \
        -background none -gravity center -extent 240x240 \
        -channel RGB -fill '#CBA6F7' -colorize 100 +channel \
        -background none -rotate "$angle" -gravity center -extent 240x240 +repage -depth 8 \
        "$themeDir/throbber-$(printf '%02d' "$i").png"
    done

    sed -i \
      -e "s|^ImageDir=.*|ImageDir=$themeDir|" \
      -e 's|^VerticalAlignment=.*|VerticalAlignment=.8|' \
      -e 's|^TitleVerticalAlignment=.*|TitleVerticalAlignment=.15|' \
      -e 's|^BackgroundEndColor=.*|&\nScaleBackgroundImage=true|' \
      "$themeDir/catppuccin-mocha.plymouth"
  '';
in {
  config = {
    boot.loader.systemd-boot.enable = config.my.boot.loader == "systemd-boot";
    boot.loader.systemd-boot.configurationLimit = 10;
    boot.loader.efi.canTouchEfiVariables = config.my.boot.efi;

    boot.loader.limine = lib.mkIf (config.my.boot.loader == "limine") {
      enable = true;
      efiSupport = config.my.boot.efi;
      biosSupport = !config.my.boot.efi;
      biosDevice = lib.mkIf (!config.my.boot.efi && config.my.boot.device != null) config.my.boot.device;
      maxGenerations = 10;

      # Editing a boot entry would allow init=/bin/sh; keep it off.
      enableEditor = false;

      # Catppuccin Mocha theme: NixOS wallpaper, matching palette, blue title.
      style = {
        wallpapers = [pkgs.nixos-artwork.wallpapers.catppuccin-mocha.gnomeFilePath];
        wallpaperStyle = "stretched";
        backdrop = "1E1E2E";
        graphicalTerminal = {
          background = "1E1E2E";
          foreground = "CDD6F4";
          brightBackground = "313244";
          brightForeground = "F5E0DC";
          palette = "1E1E2E;F38BA8;A6E3A1;F9E2AF;89B4FA;CBA6F7;94E2D5;CDD6F4";
          brightPalette = "585B70;F38BA8;A6E3A1;F9E2AF;89B4FA;CBA6F7;94E2D5;F5E0DC";
        };
        interface = {
          branding = "NixOS";
          brandingColor = "89B4FA";
          helpColor = "A6E3A1";
          helpColorBright = "F9E2AF";
        };
      };

      # Scan every ESP on every attached disk and append entries for other
      # OSes (Windows, CachyOS/other Limine, systemd-boot, GRUB, rEFInd, UKIs).
      # Runs as root during the rebuild, so it uses the same sudo prompt.
      extraInstallCommands = ''
        PATH=${pkgs.util-linux}/bin:${pkgs.python3}/bin:$PATH \
          ${pkgs.python3}/bin/python3 ${../../scripts/detect-boot-entries.py} \
          /boot/limine/limine.conf || true
      '';
    };

    boot.loader.grub.enable = config.my.boot.loader == "grub";
    boot.loader.grub.efiSupport = config.my.boot.efi;
    boot.loader.grub.device = lib.mkIf (!config.my.boot.efi) config.my.boot.device;

    # Catppuccin Mocha splash, matching the Limine theme.
    # UseSimpledrm: draw on the firmware framebuffer at once instead of waiting
    # 8 s for the NVIDIA driver (which only appears late in boot).
    boot.plymouth = {
      enable = true;
      theme = "catppuccin-mocha";
      themePackages = [splashTheme];
      extraConfig = "UseSimpledrm=1";
    };

    # Without quiet, systemd prints its service log over the splash.
    boot.kernelParams = ["quiet"];
  };
}
