# Desktop applications and launchers.
{
  config,
  lib,
  pkgs,
  lpc,
  umbrielSettings,
  niriSettings,
  ...
}: let
  # OnlyOffice only lists fonts it scans itself and skips the symlinked NixOS
  # system fonts, so Liberation Sans/Serif never show in its list. Copy the
  # real TTFs into its bundled font dir to make them selectable.
  onlyoffice = pkgs.callPackage (pkgs.path + "/pkgs/by-name/on/onlyoffice-desktopeditors/package.nix") {
    buildFHSEnv = args:
      pkgs.buildFHSEnv (args
        // {
          targetPkgs = fhsPkgs:
            map (p:
              if (p.pname or "") == "onlyoffice-desktopeditors"
              then
                p.overrideAttrs (old: {
                  installPhase =
                    (old.installPhase or "")
                    + ''
                      mkdir -p $out/share/desktopeditors/fonts/liberation
                      cp ${pkgs.liberation_ttf}/share/fonts/truetype/Liberation*.ttf $out/share/desktopeditors/fonts/liberation/
                    '';
                })
              else p)
            (args.targetPkgs fhsPkgs);
        });
  };

  # Pinned nixpkgs ships Discord 1.0.171 without writing the module root into
  # build_info.json, so it cannot find discord_desktop_core. Mirror the current
  # nixpkgs fix until the pinned channel catches up.
  discord = pkgs.discord.override {
    unwrappedDiscord = pkgs.discord.passthru.unwrappedDiscord.overrideAttrs (old: {
      nativeBuildInputs = (old.nativeBuildInputs or []) ++ [pkgs.jq];
      postInstall =
        ''
          for app in $out/opt/*/; do
            jq --arg root "''${app}modules" '. + { disableUpdater: true, localModulesRoot: $root }' \
              "$app/resources/build_info.json" > build_info.json
            install -m444 build_info.json "$app/resources/build_info.json"
          done
        ''
        + (old.postInstall or "");
    });
  };

  # ZapFast cannot create a GL context on the Intel GPU under native Wayland
  # (glutin rejects mesa's EGL display handle), and the XWayland+mesa fallback
  # is not reliable across boots. Running it on the dGPU works consistently,
  # so wrap the stock package to launch through nvidia-offload on PRIME hosts.
  zapfastStock = pkgs.zapfast;
  zapfastPkg =
    if config.hardware.nvidia.prime.offload.enable
    then let
      launcher = pkgs.writeShellScript "zapfast-wrapper" ''
        exec nvidia-offload ${zapfastStock}/bin/zapfast "$@"
      '';
    in
      pkgs.symlinkJoin {
        name = "zapfast-${zapfastStock.version}";
        paths = [zapfastStock];
        postBuild = ''
          rm $out/bin/zapfast
          install -m755 ${launcher} $out/bin/zapfast
        '';
      }
    else zapfastStock;
in {
  # Run AppImages (ArtCraft Launcher installs PdfCraft/PhotoCraft/... as AppImages).
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  environment.systemPackages = with pkgs;
    [
      # CachyOS Noctalia defaults (adapted from cachyos-hypr-noctalia)
      kitty
      luciole
      # Luciole preview helpers: PDF, 7z, thumbnailer sandbox, image loaders,
      # and terminal actions.
      poppler-utils
      _7zz
      bubblewrap
      glycin-loaders
      xdg-terminal-exec
      kdePackages.kde-cli-tools
      gnome-text-editor
      gnome-notes
      evolution-data-server
      gnome-calculator
      qview
      imv
      mpv
      converseen
      curtail
      discord
      localsend
      spotify

      # Crane lift planner (packaged in zhafribs/lifting-plan-calculator)
      lpc.packages.${pkgs.stdenv.hostPlatform.system}.default

      # Settings GUIs (zhafribs/umbriel-settings, zhafribs/niri-settings)
      umbrielSettings.packages.${pkgs.stdenv.hostPlatform.system}.default
      niriSettings.packages.${pkgs.stdenv.hostPlatform.system}.default

      # Office / creative
      onlyoffice
      (callPackage ../../pkgs/mailcraft {})

      # Proton Drive desktop (GUI + Rust sync engine, official CLI backend)
      proton-drive

      # ArtCraft creative suite (prebuilt apps from the community flake)
      artcraft.photocraft
      artcraft.vectorcraft
      artcraft.filmcraft
      artcraft.lightcraft
      artcraft.effectcraft
      artcraft.designcraft
      artcraft.figcraft
      artcraft.soundcraft
      artcraft.pdfcraft
      artcraft.gridcraft
      artcraft.wordcraft
      artcraft.deckcraft
      artcraft.cadcraft
      artcraft.craft-anything

      # Screenshots / clipboard / hardware
      grim
      slurp
      wl-clipboard
      brightnessctl
      ddcutil
      xwayland-satellite
      hyprpicker
      fastfetch

      # Disk tools
      gparted
      ventoy-full-qt
      smartmontools

      # Theming + fonts (Noctalia templates theme kitty/GTK/Qt)
      nwg-look
      qt6Packages.qt6ct
      adw-gtk3
      xsettingsd
      kdePackages.breeze-icons
      papirus-icon-theme
      noto-fonts
      noto-fonts-color-emoji

      # Shell/desktop basics
      bibata-cursors
      sound-theme-freedesktop
    ]
    ++ lib.optionals (config.my.hardware.gpu == "nvidia") [zapfastPkg];
}
