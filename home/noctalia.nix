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

  # Upstream niri-displays, plus persistence into the shared outputs state and hiding its
  # bar widget outside a Niri session. Loaded as a higher-precedence local
  # source so the community copy of the same plugin id is overridden.
  niriDisplays =
    pkgs.runCommand "noctalia-plugin-niri-displays" {
      nativeBuildInputs = [pkgs.patch];
    } ''
      cp -a ${noctalia-community-plugins}/niri-displays $out
      chmod -R u+w $out
      patch -d $out -p1 < ${../patches/noctalia-niri-displays.patch}
    '';

  # Upstream keybind cheatsheet, plus Niri `include ... optional=true` support
  # and cached groups/staged snapshot loading with smaller render chunks so the
  # panel stays inside the 25 ms Luau CPU budget on PTI CPUs.
  keybindCheatsheet =
    pkgs.runCommand "noctalia-plugin-keybind-cheatsheet" {
      nativeBuildInputs = [pkgs.patch];
    } ''
      cp -a ${noctalia-community-plugins}/keybind-cheatsheet $out
      chmod -R u+w $out
      patch -d $out -p1 < ${../patches/noctalia-keybind-cheatsheet-optional.patch}
      patch -d $out -p1 < ${../patches/noctalia-keybind-cheatsheet-budget.patch}
    '';

  localPlugins = pkgs.runCommand "noctalia-local-plugins" {} ''
    mkdir -p $out
    cp -a ${niriDisplays} $out/niri-displays
    cp -a ${keybindCheatsheet} $out/keybind-cheatsheet
  '';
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
  # gray session without the shell; restart while the graphical session lives.
  systemd.user.services.noctalia.Service.Restart = lib.mkForce "always";

  # The upstream Home Manager module validates the declarative config at build
  # time and installs the validated copy into ~/.config/noctalia/config.toml.

  xdg.configFile."noctalia/umbriel-settings-palette.json".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/noctalia/umbriel-settings-palette.json";

  xdg.configFile."noctalia/niri-settings-palette.json".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/noctalia/niri-settings-palette.json";

  # Runtime settings (enabled plugins, widget state) live in this repo, so a GUI
  # change survives a reinstall without touching Nix.
  xdg.stateFile."noctalia/settings.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/noctalia/state/settings.toml";

  # Keep the OpenCode Go API key out of the tracked runtime state. Noctalia
  # merges this fragment before settings.toml and before config.toml
  # alphabetically (99- < config.toml), so never add an api_key to config.toml;
  # change only the secret source.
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
        "noctalia/umbriel-companion",
        "muhammadessam/umbriel-monitor-control",
        "raycursive/niri-displays",
        "zumik3-del/opencode-go-usage",
    ]

    # Browsable catalog: the pinned flake inputs, not a runtime git clone.
    # Plugin versions therefore follow flake.lock: `nix flake update` plus a
    # rebuild is what updates them, and nothing is cloned or copied at startup.
    [[plugins.source]]
    name = "official"
    kind = "path"
    location = "${noctalia-official-plugins}"
    enabled = true

    [[plugins.source]]
    name = "community"
    kind = "path"
    location = "${noctalia-community-plugins}"
    enabled = true

    [[plugins.source]]
    name = "local"
    kind = "path"
    location = "${localPlugins}"
    enabled = true

    # Nix Monitor: make the panel's Update button run our flake update
    # instead of doing nothing (update_command defaults to empty).
    [plugin_settings."avivbintangaringga/nix-monitor"]
    branch = "nixos-26.11"
    update_command = 'cd ~/nixos-btw && nix flake update --flake ~/nixos-btw && direnv export fish >/dev/null 2>&1 && bash ~/nixos-btw/activate.sh'

    # Keybind cheatsheet: force the niri parser and show what each key does.
    [plugin_settings."kenn/keybind-cheatsheet"]
    niri_config = "${config.home.homeDirectory}/.config/niri/config.kdl"
    compositor = "niri"
    columns = 2
    merge_sequential = true
    show_actions = true
    show_undescribed = true

    # Umbriel monitor-control widget follows the shared outputs state.
    [plugin_settings."muhammadessam/umbriel-monitor-control"]
    config_path = "~/nixos-btw/home/apps/umbriel/config.d/outputs.local.toml"
  '';
}
