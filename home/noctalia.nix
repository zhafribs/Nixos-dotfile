# Noctalia config, runtime state, and plugin sources.
{config, ...}: let
  repo = "${config.home.homeDirectory}/nixos-btw";
in {
  # Noctalia hand-written config. Keep it as a single file so extra generated
  # fragments (plugin sources) can live next to it.
  xdg.configFile."noctalia/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/noctalia/config.toml";

  # Plugin state lives in this repo, so a plugin installed from the Noctalia
  # GUI survives a reinstall without touching Nix.
  xdg.stateFile."noctalia/settings.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/noctalia/state/settings.toml";
  xdg.stateFile."noctalia/plugins/materialized".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/noctalia/state/plugins/materialized";

  xdg.configFile."noctalia/90-plugins.toml".text = ''
    [plugins]
    auto_update = "none"

    # Baseline only: the runtime state above normally decides. Kept so a
    # reset of the GUI state falls back to a sane set.
    enabled = [
        "avivbintangaringga/nix-monitor",
        "tmelik/system-monitor",
        "kenn/keybind-cheatsheet",
    ]

    # Browsable catalog, cloned on demand when you open "Browse store".
    [[plugins.source]]
    name = "official"
    kind = "git"
    location = "https://github.com/noctalia-dev/official-plugins"
    enabled = true

    [[plugins.source]]
    name = "community"
    kind = "git"
    location = "https://github.com/noctalia-dev/community-plugins"
    enabled = true

    # Nix Monitor: make the panel's Update button run our flake update
    # instead of doing nothing (update_command defaults to empty).
    [plugin_settings."avivbintangaringga/nix-monitor"]
    branch = "nixos-26.11"
    update_command = 'cd ~/nixos-btw && nix flake update nixpkgs && bash ~/nixos-btw/activate.sh'

    # Keybind cheatsheet: force the niri parser and show what each key does.
    [plugin_settings."kenn/keybind-cheatsheet"]
    niri_config = "${config.home.homeDirectory}/.config/niri/config.kdl"
    compositor = "niri"
    columns = 2
    merge_sequential = true
    show_actions = true
    show_undescribed = true
  '';
}
