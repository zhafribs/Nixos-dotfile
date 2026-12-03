# CLI quality-of-life: shell, prompt, search, cd, git, direnv, USB automount.
{
  config,
  pkgs,
  local,
  ...
}: let
  wrapScript = name: script: bins:
    pkgs.writeShellScriptBin name ''
      export PATH="${pkgs.lib.makeBinPath bins}:$PATH"
      exec ${pkgs.bash}/bin/bash ${script} "$@"
    '';

  wrapPython = name: script: bins:
    pkgs.writeShellScriptBin name ''
      export PATH="${pkgs.lib.makeBinPath bins}:$PATH"
      exec ${pkgs.python3}/bin/python3 ${script} "$@"
    '';

  gpuPowerDisplay = pkgs.writeShellScriptBin "gpu-power-display" ''
    state="''${XDG_RUNTIME_DIR:-/tmp}/gpu-power"
    if [ -r "$state" ]; then
      ${pkgs.coreutils}/bin/cat "$state"
      exit 0
    fi
    command -v nvidia-smi >/dev/null 2>&1 || exit 0
    value="$(nvidia-smi --query-gpu=power.draw --format=csv,noheader,nounits 2>/dev/null || true)"
    case "$value" in
      "" | "N/A" | "[N/A]") ;;
      *) printf 'GPU %s W' "$value" ;;
    esac
  '';
in {
  programs = {
    fish = {
      enable = true;
      generateCompletions = true;

      shellAliases = {
        cat = "bat";
        top = "btop";
        rebuild = "bash ~/nixos-btw/activate.sh";
        update = "nix flake update --flake ~/nixos-btw && bash ~/nixos-btw/activate.sh";
        pull = "cd ~/nixos-btw && git status && git pull --ff-only && bash ~/nixos-btw/activate.sh";
        push = "bash ~/nixos-btw/scripts/git-sync.sh";
      };

      interactiveShellInit = ''
        set -g fish_greeting ""
        fastfetch
        fish_add_path ~/.local/bin
      '';
    };

    starship = {
      enable = true;
      enableFishIntegration = true;
    };

    zoxide = {
      enable = true;
      enableFishIntegration = true;
      options = ["--cmd cd"];
    };

    fzf = {
      enable = true;
      enableFishIntegration = true;
      defaultCommand = "fd --type f --hidden --exclude .git";
    };

    bat.enable = true;

    lsd = {
      enable = true;
      settings = {
        date = "relative";
        icons.when = "auto";
      };
    };

    direnv = {
      enable = true;
      enableFishIntegration = true;
      nix-direnv.enable = true;
      silent = true;
    };

    nh = {
      enable = true;
      flake = "${config.home.homeDirectory}/nixos-btw";
    };

    git = {
      enable = true;
      settings.user = {
        name = local.gitUserName;
        email = local.gitEmail;
      };
    };
  };

  home.packages = [
    pkgs.fd
    gpuPowerDisplay
    (wrapScript "ocr-grab" ../scripts/ocr-grab [
      pkgs.grim
      pkgs.slurp
      pkgs.tesseract
      pkgs.wl-clipboard
      pkgs.libnotify
      pkgs.coreutils
    ])
    (wrapScript "qr-scan" ../scripts/qr-scan [
      pkgs.grim
      pkgs.slurp
      pkgs.zbar
      pkgs.wl-clipboard
      pkgs.libnotify
      pkgs.xdg-utils
      pkgs.coreutils
    ])
    (wrapScript "color-pick" ../scripts/color-pick [
      pkgs.hyprpicker
      pkgs.wl-clipboard
      pkgs.libnotify
    ])
    (wrapScript "songrec-grab" ../scripts/songrec-grab [
      pkgs.songrec
      pkgs.wl-clipboard
      pkgs.libnotify
    ])
    (wrapPython "discord-compress" ../scripts/discord-compress [
      pkgs.ffmpeg
      pkgs.coreutils
    ])
  ];

  # zoxide's startup doctor warns about its own fish init order; the hook works.
  home.sessionVariables._ZO_DOCTOR = "0";

  services.udiskie = {
    enable = true;
    settings.program_options.file_manager = "${pkgs.kdePackages.dolphin}/bin/dolphin";
  };
}
