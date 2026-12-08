# System-wide theming and fonts.
#
# Stylix generates its palette from the same wallpaper Noctalia uses, so the
# CLI tools follow the wallpaper too. Noctalia still owns kitty/GTK/Qt/btop
# colors (it templates them from the wallpaper), so those Stylix targets stay
# disabled to avoid fighting the symlinked app configs in home/apps.
{pkgs, ...}: {
  stylix = {
    enable = true;
    polarity = "dark";
    image = ../home/apps/noctalia/wallpapers/current.jpg;

    fonts = {
      monospace = {
        package = pkgs.nerd-fonts.jetbrains-mono;
        name = "JetBrainsMono Nerd Font";
      };
      sansSerif = {
        package = pkgs.noto-fonts;
        name = "Noto Sans";
      };
      serif = {
        package = pkgs.noto-fonts;
        name = "Noto Serif";
      };
      emoji = {
        package = pkgs.noto-fonts-color-emoji;
        name = "Noto Color Emoji";
      };
      sizes = {
        terminal = 10;
        applications = 11;
        desktop = 11;
        popups = 11;
      };
    };

    cursor = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
      size = 24;
    };

    targets = {
      gtk.enable = false;
      qt.enable = false;
      fish.enable = false;
      limine.enable = false;
      console.enable = false;
      plymouth.enable = false;
    };
  };

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.fira-code
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    # Metric-compatible substitutes so Word documents keep their layout:
    # Calibri -> Carlito, Cambria -> Caladea.
    carlito
    caladea
    liberation_ttf
  ];

  fonts.fontconfig.defaultFonts = {
    monospace = ["JetBrainsMono Nerd Font"];
    sansSerif = ["Noto Sans"];
    serif = ["Noto Serif"];
    emoji = ["Noto Color Emoji"];
  };

  # Arial, Times New Roman, Calibri and Cambria already resolve through
  # fontconfig's metric aliases. Aptos (and its variants) has no metric
  # clone, so map it to Carlito; Calibri Light has no clone either.
  fonts.fontconfig.localConf = ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <alias binding="same">
        <family>Aptos</family>
        <accept><family>Carlito</family></accept>
      </alias>
      <alias binding="same">
        <family>Aptos Display</family>
        <accept><family>Carlito</family></accept>
      </alias>
      <alias binding="same">
        <family>Calibri Light</family>
        <accept><family>Carlito</family></accept>
      </alias>
    </fontconfig>
  '';
}
