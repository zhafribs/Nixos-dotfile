# GNOME app settings (stored in dconf, not under ~/.config).
{
  dconf.settings = {
    "org/gnome/desktop/interface" = {
      # Icons and cursors are owned by umbriel-settings and the Noctalia
      # papirus-icons template (GTK/Qt/xsettingsd + GSettings).
      # adw-gtk3 exposes the named colors Noctalia recolors, so GTK3 apps
      # (GNOME Notes/bijiben) follow the theme instead of stock Adwaita.
      gtk-theme = "adw-gtk3-dark";
    };

    "org/gnome/TextEditor" = {
      restore-session = false;
    };
  };
}
