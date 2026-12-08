# Desktop applications and launchers.
{
  config,
  pkgs,
  lpc,
  ...
}: let
  # OnlyOffice ignores the NixOS system fonts and its scanner skips symlinks
  # (including its own /usr/share/fonts entries). Copy the Office fonts into
  # its bundled font dir, which it scans recursively.
  msOfficeFonts = pkgs.callPackage ../../pkgs/ms-office-fonts {};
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
                      mkdir -p $out/share/desktopeditors/fonts/ms-office
                      cp ${msOfficeFonts}/share/fonts/*.ttf $out/share/desktopeditors/fonts/ms-office/
                    '';
                })
              else p)
            (args.targetPkgs fhsPkgs);
        });
  };

  # ZapFast cannot create a GL context on the Intel GPU under native Wayland
  # (glutin rejects mesa's EGL display handle), and the XWayland+mesa fallback
  # is not reliable across boots. Running it on the dGPU works consistently,
  # so that is the only launcher we install.
  zapfastPkg = pkgs.zapfast;

  # PRIME laptops need nvidia-offload; on NVIDIA-only desktops run it directly.
  zapfastCmd =
    if config.hardware.nvidia.prime.offload.enable
    then "nvidia-offload ${zapfastPkg}/bin/zapfast"
    else "${zapfastPkg}/bin/zapfast";
in {
  # Run AppImages (ArtCraft Launcher installs PdfCraft/PhotoCraft/... as AppImages).
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  environment.systemPackages = with pkgs; [
    # CachyOS Noctalia defaults (adapted from cachyos-hypr-noctalia)
    kitty
    kdePackages.dolphin
    kdePackages.kde-cli-tools
    gnome-text-editor
    gnome-notes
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

    zapfastPkg
    (writeShellScriptBin "zapfast-nvidia" ''
      exec ${zapfastCmd} "$@"
    '')

    # Office / creative
    onlyoffice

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

    # Theming + fonts (Noctalia templates theme kitty/GTK/Qt)
    nwg-look
    qt6Packages.qt6ct
    adw-gtk3
    xsettingsd
    kdePackages.breeze-icons
    noto-fonts
    noto-fonts-color-emoji

    # Shell/desktop basics
    bibata-cursors
    sound-theme-freedesktop
  ];
}
