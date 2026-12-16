# CLI quality-of-life: shell, prompt, search, cd, git, direnv, USB automount.
{
  config,
  lib,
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

  pdfCompress = wrapScript "pdf-compress" ../scripts/desktop/pdf-compress [
    pkgs.ghostscript
    pkgs.coreutils
  ];
in {
  programs = {
    fish = {
      enable = true;
      generateCompletions = true;

      shellAliases = {
        cat = "bat";
        top = "btop";
        clean = "nh clean all --keep-since 7d --keep 3";
      };

      functions = {
        rebuild = ''
          set -l cache ~/.cache/nixos-btw
          mkdir -p $cache
          bash ~/nixos-btw/activate.sh 2>&1 | tee $cache/last.log
          set -l rc $pipestatus[1]
          if test $rc -ne 0
            cp $cache/last.log $cache/last-failure.log
          else
            rm -f $cache/last-failure.log
          end
          return $rc
        '';
        fix = ''
          cd ~/nixos-btw
          set -l fail ~/.cache/nixos-btw/last-failure.log
          if test (count $argv) -gt 0
            opencode run --agent maintenance -- $argv
          else if test -f $fail
            opencode run --agent maintenance --file $fail "Fix the failed command in the attached log. Read handoff.md, verify before finishing, and do not switch or push."
          else
            opencode run --agent maintenance "Run the repository verification and check for current issues. Read handoff.md, do not switch or push."
          end
        '';
        pull = ''
          cd ~/nixos-btw
          set -l cache ~/.cache/nixos-btw
          mkdir -p $cache
          begin
            git status
            and git pull --ff-only
            and begin
              direnv export fish >/dev/null 2>&1
              bash ~/nixos-btw/activate.sh
            end
          end 2>&1 | tee $cache/last.log
          set -l rc $pipestatus[1]
          if test $rc -ne 0
            cp $cache/last.log $cache/last-failure.log
          else
            rm -f $cache/last-failure.log
          end
          return $rc
        '';
        push = ''
          set -l cache ~/.cache/nixos-btw
          mkdir -p $cache
          bash ~/nixos-btw/scripts/repo/git-sync.sh 2>&1 | tee $cache/last.log
          set -l rc $pipestatus[1]
          if test $rc -ne 0
            cp $cache/last.log $cache/last-failure.log
          else
            rm -f $cache/last-failure.log
          end
          return $rc
        '';
        update = ''
          cd ~/nixos-btw
          set -l cache ~/.cache/nixos-btw
          mkdir -p $cache
          begin
            bash ~/nixos-btw/scripts/repo/update-phonebox.sh
            and bash ~/nixos-btw/scripts/repo/update-mailcraft.sh
            and nix flake update --flake ~/nixos-btw
            and begin
              direnv export fish >/dev/null 2>&1
              bash ~/nixos-btw/activate.sh
            end
          end 2>&1 | tee $cache/last.log
          set -l rc $pipestatus[1]
          if test $rc -ne 0
            cp $cache/last.log $cache/last-failure.log
          else
            rm -f $cache/last-failure.log
          end
          return $rc
        '';
        # Restore the saved OpenCode credentials and chat once per machine.
        # The marker makes each import a no-op after the first success.
        opencode = ''
          set -l auth ~/.config/secrets/opencode-auth.json
          set -l auth_marker ~/.local/state/opencode/ventoy-auth-imported
          if test -f $auth; and not test -e $auth_marker
            command opencode auth import $auth >/dev/null 2>&1
            and begin
              mkdir -p (dirname $auth_marker)
              touch $auth_marker
            end
          end
          set -l backup "/run/media/$USER/Ventoy/Nixos Files/opencode-session.json"
          set -l target "/run/media/$USER/Ventoy/Nixos Files"
          set -l marker ~/.local/state/opencode/ventoy-chat-imported
          if test -f $backup; and not test -e $marker
            command opencode session import $backup --directory $target >/dev/null 2>&1
            and begin
              mkdir -p (dirname $marker)
              touch $marker
            end
          end
          command opencode $argv
        '';
      };

      interactiveShellInit = ''
        set -g fish_greeting ""
        fastfetch
        fish_add_path ~/.local/bin
        if test -r ~/.config/secrets/github_token
          set -gx GH_TOKEN (cat ~/.config/secrets/github_token)
        end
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
      # Load the flake without a per-machine `direnv allow`, including after a
      # fresh install or a `.envrc` change.
      config.whitelist.prefix = ["${config.home.homeDirectory}/nixos-btw"];
    };

    nh = {
      enable = true;
      flake = "${config.home.homeDirectory}/nixos-btw";
    };

    git = {
      enable = true;
      settings = {
        user = {
          name = local.gitUserName;
          email = local.gitEmail;
        };
        # Authenticate git with the token restored from the Ventoy stick, so
        # a fresh install never needs `gh auth login` or setup-git again.
        credential."https://github.com".helper = "!f() { test \"$1\" = get && echo \"username=${local.username}\" && echo \"password=$(cat \"$HOME/.config/secrets/github_token\")\"; }; f";
      };
    };
  };

  home.packages = [
    pkgs.fd
    pkgs.ncdu
    (wrapScript "ocr-grab" ../scripts/desktop/ocr-grab [
      pkgs.grim
      pkgs.slurp
      pkgs.tesseract
      pkgs.wl-clipboard
      pkgs.libnotify
      pkgs.coreutils
    ])
    (wrapScript "qr-scan" ../scripts/desktop/qr-scan [
      pkgs.grim
      pkgs.slurp
      pkgs.zbar
      pkgs.wl-clipboard
      pkgs.libnotify
      pkgs.xdg-utils
      pkgs.coreutils
    ])
    (wrapScript "color-pick" ../scripts/desktop/color-pick [
      pkgs.hyprpicker
      pkgs.wl-clipboard
      pkgs.libnotify
    ])
    (wrapScript "window-shot" ../scripts/desktop/window-shot [
      pkgs.coreutils
      pkgs.libnotify
    ])
    (pkgs.writeShellScriptBin "flatpak-sync" ''
      export PATH="${pkgs.lib.makeBinPath [pkgs.flatpak]}:$PATH"
      exec ${pkgs.bash}/bin/bash ${../scripts/system/flatpak-sync} ${../scripts/data/flatpak-apps.txt} "$@"
    '')
    pdfCompress
    (pkgs.writeShellScriptBin "pdf-compress-gui" ''
      export PATH="${pkgs.lib.makeBinPath [pkgs.zenity pkgs.coreutils]}:$PATH"
      export PDF_COMPRESS="${pdfCompress}/bin/pdf-compress"
      exec ${pkgs.bash}/bin/bash ${../scripts/desktop/pdf-compress-gui} "$@"
    '')
    (wrapScript "songrec-grab" ../scripts/desktop/songrec-grab [
      pkgs.songrec
      pkgs.wl-clipboard
      pkgs.libnotify
    ])
    (wrapPython "discord-compress" ../scripts/desktop/discord-compress [
      pkgs.ffmpeg
      pkgs.coreutils
    ])
    (wrapPython "mic-toggle" ../scripts/desktop/mic-toggle [pkgs.pulseaudio])
    (pkgs.writeShellScriptBin "phonebox-save" ''
      exec ${pkgs.python3}/bin/python3 ${config.home.homeDirectory}/nixos-btw/scripts/desktop/phonebox-save "$@"
    '')
    # Random orientation per launch; the 3D spin logo is static without --watch.
    (pkgs.writeShellScriptBin "fastfetch" ''
      exec ${pkgs.fastfetch}/bin/fastfetch \
        --logo-type spin \
        --logo-spin-angle "$((RANDOM % 360))" \
        --logo-spin-tilt "$((RANDOM % 37 - 18))" \
        "$@"
    '')
    (pkgs.writeShellScriptBin "fastfetch-spin" ''
      direction=$((RANDOM % 2 ? 1 : -1))
      exec ${pkgs.fastfetch}/bin/fastfetch \
        --logo-type spin \
        --logo-spin-angle "$((RANDOM % 360))" \
        --logo-spin-tilt "$((RANDOM % 37 - 18))" \
        --logo-spin-speed-per-round "$((direction * 4))" \
        --dynamic-interval 100 \
        "$@"
    '')
  ];

  # Keep the user-only Flatpak path out of the system-wide XDG_DATA_DIRS:
  # the greeter user cannot read this home, and dbus-daemon logs a permission
  # error for it. The user session gets it here instead.
  home.sessionVariables.XDG_DATA_DIRS = lib.concatStringsSep ":" [
    "${config.home.homeDirectory}/.local/share/flatpak/exports/share"
    "/var/lib/flatpak/exports/share"
    "${config.home.profileDirectory}/share"
    "/run/current-system/sw/share"
  ];

  # zoxide's startup doctor warns about its own fish init order; the hook works.
  home.sessionVariables._ZO_DOCTOR = "0";

  services.udiskie = {
    enable = true;
    settings.program_options.file_manager = "${pkgs.luciole}/bin/luciole";
  };
}
