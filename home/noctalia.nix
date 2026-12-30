# Noctalia config, runtime state, and plugin sources.
{
  config,
  lib,
  pkgs,
  noctalia,
  umbriel,
  noctalia-official-plugins,
  noctalia-community-plugins,
  ...
}: let
  repo = "${config.home.homeDirectory}/nixos-btw";
  inherit
    ((import ./noctalia-plugins.nix {
      inherit pkgs noctalia-official-plugins noctalia-community-plugins;
    }))
    localPlugins
    ;
in {
  imports = [noctalia.homeModules.default];

  programs.noctalia = {
    enable = true;
    systemd.enable = true;
    checkConfig = true;
    settings = ./apps/noctalia/config.toml;
    extraPackages = [
      pkgs.coreutils
      pkgs.gawk
      pkgs.git
      pkgs.gnugrep
      pkgs.niri
      pkgs.nix
      pkgs.nixos-rebuild-ng
      pkgs.procps
      umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
  };

  # A Wayland ECONNRESET exits Noctalia cleanly, so on-failure would leave a
  # gray session without the shell; restart while the graphical session lives,
  # but bound crash loops.
  systemd.user.services.noctalia = {
    Unit = {
      StartLimitIntervalSec = 60;
      StartLimitBurst = 5;
    };
    Service = {
      Restart = lib.mkForce "always";
      RestartSec = "5";
    };
  };

  assertions = [
    {
      assertion = !config.stylix.targets.noctalia.enable;
      message = "Noctalia owns its wallpaper-derived palette; keep stylix.targets.noctalia disabled.";
    }
  ];

  # The upstream Home Manager module validates the declarative config at build
  # time and installs the validated copy into ~/.config/noctalia/config.toml.

  xdg.configFile."noctalia/umbriel-settings-palette.json".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/noctalia/umbriel-settings-palette.json";

  xdg.configFile."noctalia/niri-settings-palette.json".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/noctalia/niri-settings-palette.json";

  # Per-session keybind bar widget; config.toml includes
  # sessions/${XDG_CURRENT_DESKTOP}.toml and falls back to sessions/.toml.
  xdg.configFile."noctalia/sessions/niri.toml".text = ''
    [widget.keybinds]
    type = "kenn/keybind-cheatsheet:keybinds"
  '';
  xdg.configFile."noctalia/sessions/umbriel.toml".text = ''
    [widget.keybinds]
    type = "soul/umbriel-keybinds:bar"
  '';
  xdg.configFile."noctalia/sessions/.toml".text = ''
    [widget.keybinds]
    type = "soul/umbriel-keybinds:bar"
  '';

  # Runtime settings (enabled plugins, widget state) live in this repo, so a GUI
  # change survives a reinstall without touching Nix.
  xdg.stateFile."noctalia/settings.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/noctalia/state/settings.toml";

  # Mirror the store-built plugins into the data dir before Noctalia starts or
  # reloads; its file watchers then stay off the immutable store paths.
  home.activation.noctaliaPlugins = lib.hm.dag.entryAfter ["writeBoundary"] ''
    dest="${config.xdg.dataHome}/noctalia/nix-plugins"
    stamp="${config.xdg.stateHome}/noctalia-plugins-source"
    src=${localPlugins}
    if [ ! -d "$dest" ] || [ "$(cat "$stamp" 2>/dev/null || true)" != "$src" ]; then
      tmp="$dest.tmp"
      rm -rf "$tmp"
      mkdir -p "$tmp"
      cp -a "$src"/. "$tmp"/
      chmod -R u+w "$tmp"
      rm -rf "$dest"
      mv "$tmp" "$dest"
      mkdir -p "$(dirname "$stamp")"
      printf '%s\n' "$src" > "$stamp"
      if ${pkgs.systemd}/bin/systemctl --user is-active --quiet noctalia.service 2>/dev/null; then
        ${pkgs.systemd}/bin/systemctl --user try-restart noctalia.service >/dev/null 2>&1 || true
      fi
    fi
  '';

  # Keep the OpenCode Go API key out of the tracked runtime state. Noctalia
  # merges this fragment before settings.toml and before config.toml
  # alphabetically (99- < config.toml), so never add an api_key to config.toml;
  # change only the secret source.
  home.activation.noctaliaTemplates = lib.hm.dag.entryAfter ["writeBoundary" "noctaliaPlugins"] ''
    noctalia_bin=${lib.getExe' noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default "noctalia"}
    if ${pkgs.systemd}/bin/systemctl --user is-active --quiet noctalia.service 2>/dev/null; then
      "$noctalia_bin" msg config-reload >/dev/null 2>&1 || true
      "$noctalia_bin" msg templates-apply >/dev/null 2>&1 || true
    fi
  '';
  home.activation.noctaliaOpencodeGoUsageSecret = lib.hm.dag.entryAfter ["writeBoundary"] ''
    secret="$HOME/.config/secrets/opencode-go-usage"
    target="$HOME/.config/noctalia/99-opencode-go-usage-secret.toml"
    if [ -s "$secret" ]; then
      key=$(tr -d '\r\n' < "$secret")
      case "$key" in
        *\"*|*\\*)
          echo "Refusing to write an OpenCode Go API key containing a quote or backslash" >&2
          exit 1
          ;;
      esac
      mkdir -p "$(dirname "$target")"
      noctalia_secret_tmp=$(mktemp "$HOME/.config/noctalia/.99-opencode-go-usage-secret.toml.XXXXXX")
      printf '[plugin_settings."zumik3-del/opencode-go-usage"]\napi_key = "%s"\n' "$key" > "$noctalia_secret_tmp"
      chmod 600 "$noctalia_secret_tmp"
      mv "$noctalia_secret_tmp" "$target"
    else
      rm -f "$target"
    fi
  '';

  xdg.configFile."noctalia/90-plugins.toml".text = ''
    [plugins]
    auto_update = "none"

    # Default enabled set (the current top bar widgets need these); the
    # runtime state still overrides it when present.
    enabled = [
        "avivbintangaringga/nix-monitor",
        "tmelik/system-monitor",
        "kenn/keybind-cheatsheet",
        "soul/umbriel-keybinds",
        "noctalia/umbriel-companion",
        "muhammadessam/umbriel-monitor-control",
        "raycursive/niri-displays",
        "zumik3-del/opencode-go-usage",
    ]

    # Browse and install extra plugins from the upstream Git catalogs.
    # The local source is last so the 8 curated Nix-managed copies override
    # catalog copies with the same plugin IDs.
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

    # Pinned Noctalia plugins with local patches. Versions follow flake.lock:
    # `nix flake update` plus a rebuild updates them; activation mirrors them
    # into the data dir so Noctalia watches those copies instead of /nix/store.
    [[plugins.source]]
    name = "local"
    kind = "path"
    location = "${config.xdg.dataHome}/noctalia/nix-plugins"
    enabled = true

    # Nix Monitor: make the panel's Update button run our flake update
    # instead of doing nothing (update_command defaults to empty).
    [plugin_settings."avivbintangaringga/nix-monitor"]
    branch = "nixos-26.11"
    update_command = 'cd ~/nixos-btw && nix flake update --flake ~/nixos-btw && direnv export fish >/dev/null 2>&1 && bash ~/nixos-btw/activate.sh'

    # Keybind Cheatsheet: read the live Niri config and its includes for the
    # Niri session (the bar widget is selected by sessions/niri.toml).
    [plugin_settings."kenn/keybind-cheatsheet"]
    niri_config = "${config.home.homeDirectory}/.config/niri/config.kdl"
    compositor = "niri"
    columns = 2
    merge_sequential = true
    show_actions = true
    show_undescribed = true

    # Umbriel Keybinds: read the live Umbriel config and its includes
    # (`config.d/keybinds.toml`) instead of parsing the Niri mirror.
    [plugin_settings."soul/umbriel-keybinds"]
    config_path = "${config.home.homeDirectory}/.config/umbriel/config.toml"
    scan_includes = true

    # Umbriel monitor-control widget follows the shared outputs state.
    [plugin_settings."muhammadessam/umbriel-monitor-control"]
    config_path = "~/nixos-btw/home/apps/umbriel/config.d/outputs.local.toml"
  '';
}
