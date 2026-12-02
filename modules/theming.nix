# System-wide theming and fonts.
#
# Noctalia still owns kitty/GTK/Qt/btop colors (it templates them from the
# wallpaper), so those Stylix targets are disabled to avoid fighting the
# symlinked app configs in home/apps. Stylix handles the palette, fonts,
# cursor, and the CLI tools that are not Noctalia-managed.
{pkgs, ...}: {
  stylix = {
    enable = true;
    polarity = "dark";
    base16Scheme = "${pkgs.base16-schemes}/share/themes/catppuccin-mocha.yaml";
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
    };
  };

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.fira-code
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
  ];

  fonts.fontconfig.defaultFonts = {
    monospace = ["JetBrainsMono Nerd Font"];
    sansSerif = ["Noto Sans"];
    serif = ["Noto Serif"];
    emoji = ["Noto Color Emoji"];
  };
}
