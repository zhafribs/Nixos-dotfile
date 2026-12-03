# Desktop: niri (Wayland compositor) + Noctalia shell + Noctalia greeter.
# No KDE Plasma / SDDM.
#
# Noctalia shell autostarts from the generated ~/.config/niri/config.kdl
# (rendered from home/niri/*.nix).
# Login screen: Noctalia Greeter on greetd.
{
  config,
  lib,
  pkgs,
  ...
}: let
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

  # niri 26.04's session script still calls the deprecated bare
  # `systemctl --user import-environment`, which prints a warning on the login
  # VT. Backport upstream's dbus call to the installed script so the cached
  # compositor does not need a Rust rebuild. Remove when nixpkgs niri has it.
  niriPatched =
    pkgs.runCommand "niri-${pkgs.niri.version}-session-fix" {
      passthru.providedSessions = ["niri"];
    } ''
      cp -a ${pkgs.niri} $out
      chmod -R u+w $out
      sed -i 's|^    systemctl --user import-environment$|    dbus-update-activation-environment --systemd --all|' \
        $out/bin/niri-session
      sh -n $out/bin/niri-session
    '';
in {
  # ------------------------------------------------------- compositor ----
  programs.niri = {
    enable = true;
    package = niriPatched;
  };

  # Use the GTK portal for file dialogs (we use Dolphin as the file manager
  # instead of Nautilus).
  programs.niri.useNautilus = false;

  # niri's NixOS module leaves XWayland disabled; Steam and most games need it.
  programs.xwayland.enable = true;

  # Run AppImages (ArtCraft Launcher installs PdfCraft/PhotoCraft/... as AppImages).
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  # Screen recording / streaming.
  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      wlrobs
      obs-vaapi
      obs-vkcapture
      obs-pipewire-audio-capture
    ];
  };

  # nvidia-smi 620 returns N/A for live power.draw on the RTX 4060, but its
  # Power Samples section still works. Sample it for MangoHud's exec line.
  systemd.user.services.gpu-power =
    lib.mkIf (
      config.my.hardware.gpu == "nvidia" && !config.my.hardware.nvidia.prime
    ) {
      description = "Sample NVIDIA GPU power for MangoHud";
      wantedBy = ["default.target"];
      script = ''
        while true; do
          value="$(${config.hardware.nvidia.package.bin}/bin/nvidia-smi -q -d POWER 2>/dev/null | ${pkgs.gawk}/bin/awk '/Power Samples/{seen=1} seen && /Avg/{print $3; exit}')"
          if [ -n "$value" ] && [ "$value" != "N/A" ]; then
            printf 'GPU %s W' "$value" > "$XDG_RUNTIME_DIR/gpu-power.tmp"
            ${pkgs.coreutils}/bin/mv "$XDG_RUNTIME_DIR/gpu-power.tmp" "$XDG_RUNTIME_DIR/gpu-power"
          fi
          ${pkgs.coreutils}/bin/sleep 5
        done
      '';
      serviceConfig = {
        Restart = "always";
        RestartSec = 5;
      };
    };

  # ------------------------------------------------------ login screen ----
  # Noctalia Greeter (greetd). This replaces SDDM; the module also enables
  # greetd, AccountsService and Polkit.
  services.displayManager.noctalia-greeter = {
    enable = true;
    settings = {
      keyboard.layout = config.my.keyboardLayout;
      keyboard.numlock = true;
      session.default = "niri";
    };
    cursorTheme = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
    };
  };

  # The greeter's own wlroots compositor needs DRM/input devices.
  users.users.greeter.extraGroups = ["video" "render" "input"];

  # nixpkgs' noctalia-greeter module (1.7.1) does not export XDG_DATA_DIRS, so
  # the greeter cannot see the niri session directory. Upstream's own module
  # sets it; do the same here.
  services.greetd.settings.default_session.command = lib.mkForce (
    "${pkgs.coreutils}/bin/env XDG_DATA_DIRS=${config.services.displayManager.sessionData.desktops}/share "
    + "${config.services.displayManager.noctalia-greeter.package}/bin/noctalia-greeter-session"
  );

  # ----------------------------------------------------------- shell ----
  # Module comes from github:noctalia-dev/noctalia (see flake.nix).
  programs.noctalia = {
    enable = true;
    recommendedServices.enable = true; # NetworkManager, Bluetooth, UPower, PPD
  };

  # ----------------------------------------------------------- audio ----
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # ------------------------------------------------- laptop services ----
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  services.fwupd.enable = true;
  services.printing.enable = true;
  services.libinput.enable = true;

  # Expose the wallpaper stored in this repo at a stable path.
  environment.etc."wallpapers/current.jpg".source = ../home/apps/noctalia/wallpapers/current.jpg;

  # --------------------------------------------------------- session ----
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    XCURSOR_THEME = "Bibata-Modern-Ice";
    XCURSOR_SIZE = "24";
    XCURSOR_PATH = ["/run/current-system/sw/share/icons"];
    QT_QPA_PLATFORM = "wayland;xcb";
    QT_QPA_PLATFORMTHEME = "qt6ct";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
    BROWSER = "firefox";
    TERM = "xterm-kitty";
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

    zapfastPkg
    (writeShellScriptBin "zapfast-nvidia" ''
      exec ${zapfastCmd} "$@"
    '')

    # Office / creative
    onlyoffice-desktopeditors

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
