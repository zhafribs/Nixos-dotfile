# Per-user Home Manager entry point.
#
# Files under ./apps are plain, editable files in THIS repo. Home Manager
# symlinks the app's config directory to them, so edits are stored in
# ~/nixos-btw and do not require a rebuild.
{...}: {
  imports = [
    ./files.nix
    ./noctalia.nix
    ./desktop-entries.nix
    ./dconf.nix
    ./proton-drive.nix
    ./xdg.nix
    ./session.nix
    ./cli.nix
    ./opencode.nix
    ./phonebox.nix
    ./localsend.nix
    ./niri
  ];

  # Noctalia templates own these app configs (they are symlinked from
  # home/apps), so keep Stylix away from them.
  stylix.targets = {
    noctalia.enable = false;
    gnome.enable = false;
    gtk.enable = false;
    qt.enable = false;
    kitty.enable = false;
    btop.enable = false;
    kde.enable = false;
    opencode.enable = false;
    fish.enable = false;
    bat.enable = false;
    fzf.enable = false;
    gnome-text-editor.enable = false;
    gtksourceview.enable = false;
  };

  home.stateVersion = "26.11";

  # nixpkgs-unstable (27.05) with home-manager master: the release check only
  # compares version strings and would warn spuriously.
  home.enableNixpkgsReleaseCheck = false;
}
