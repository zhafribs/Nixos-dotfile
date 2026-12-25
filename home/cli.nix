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

  ytDlpNames = wrapPython "ytmp3-names" ../scripts/desktop/ytmp3-names [pkgs.ffmpeg];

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
          bash ~/nixos-btw/activate.sh 2>&1 | tee $cache/last.log | python3 ~/nixos-btw/scripts/repo/rebuild-output.py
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
          end 2>&1 | tee $cache/last.log | python3 ~/nixos-btw/scripts/repo/rebuild-output.py
          set -l rc $pipestatus[1]
          if test $rc -ne 0
            cp $cache/last.log $cache/last-failure.log
          else
            rm -f $cache/last-failure.log
          end
          return $rc
        '';
        # Restore the saved OpenCode credentials and chat once per machine,
        # and import missing integrations whenever the auth file changes.
        opencode = ''
          set -l auth ~/.config/secrets/opencode-auth.json
          set -l auth_marker ~/.local/state/opencode/ventoy-auth-imported
          if test -f $auth
            set -l auth_hash (sha256sum $auth | string split -f1 ' ')
            set -l auth_seen ""
            if test -f $auth_marker
              set auth_seen (string trim < $auth_marker)
            end
            if test "$auth_seen" != "$auth_hash"
              set -l missing (command opencode auth list --format json 2>/dev/null | python3 -c 'import json, sys; have = {item.get("id") for item in json.load(sys.stdin)}; creds = json.load(open(sys.argv[1])); json.dump([c for c in creds if c.get("integrationID") not in have], sys.stdout)' $auth)
              if test $status -eq 0
                set -l import_ok 1
                if test "$missing" != "[]"
                  printf '%s\n' $missing | command opencode auth import >/dev/null 2>&1
                  or set import_ok 0
                end
                if test $import_ok -eq 1
                  mkdir -p (dirname $auth_marker)
                  printf '%s' $auth_hash > $auth_marker
                end
              end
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
      settings =
        lib.optionalAttrs (local.gitEmail != "") {
          user = {
            name = local.gitUserName;
            email = local.gitEmail;
          };
        }
        // {
          # Authenticate git with the token restored from the Ventoy stick, so
          # a fresh install never needs `gh auth login` or setup-git again.
          credential."https://github.com".helper = "!f() { test \"$1\" = get && echo \"username=${local.username}\" && echo \"password=$(cat \"$HOME/.config/secrets/github_token\")\"; }; f";
        };
    };
  };

  home.packages = [
    pkgs.fd
    pkgs.gitleaks
    pkgs.imagemagick
    pkgs.ncdu
    pkgs.yt-dlp
    ytDlpNames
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
    (wrapPython "niri-output-save" ../scripts/desktop/niri-output-save [pkgs.niri pkgs.coreutils])
    (wrapScript "ytmp3" ../scripts/desktop/ytmp3 [
      pkgs.yt-dlp
      pkgs.ffmpeg
      pkgs.coreutils
      ytDlpNames
    ])
    (wrapScript "noctalia-export" ../scripts/system/noctalia-export [
      pkgs.gnugrep
      config.programs.noctalia.package
    ])
    (wrapScript "noctalia-diff" ../scripts/system/noctalia-diff [
      pkgs.coreutils
      pkgs.diffutils
      pkgs.gnugrep
      config.programs.noctalia.package
    ])
    (wrapScript "fsck-offline" ../scripts/system/fsck-offline.sh [
      pkgs.kexec-tools
      pkgs.systemd
      pkgs.coreutils
    ])
    (wrapScript "freeze-report" ../scripts/system/freeze-report.sh [
      pkgs.systemd
      pkgs.util-linux
      pkgs.coreutils
      pkgs.gnugrep
    ])
    (pkgs.writeShellScriptBin "phonebox-save" ''
      exec ${pkgs.python3}/bin/python3 ${config.home.homeDirectory}/nixos-btw/scripts/desktop/phonebox-save "$@"
    '')
    (pkgs.writeShellScriptBin "start-in-tray" ''
      i=0
      until busctl --user status org.kde.StatusNotifierWatcher >/dev/null 2>&1; do
        i=$((i+1))
        [ "$i" -ge 20 ] && break
        sleep 0.5
      done
      exec "$@"
    '')
  ];

  # Keep the user-only Flatpak path out of the system-wide XDG_DATA_DIRS:
  # the greeter user cannot read this home, and dbus-daemon logs a permission
  # error for it. The user session gets it here instead.
  home.sessionVariables.XDG_DATA_DIRS = lib.concatStringsSep ":" [
    "${config.home.homeDirectory}/.local/share/flatpak/exports/share"
    "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}"
    "/var/lib/flatpak/exports/share"
    "${config.home.profileDirectory}/share"
    "/run/current-system/sw/share"
  ];

  # zoxide's startup doctor warns about its own fish init order; the hook works.
  home.sessionVariables._ZO_DOCTOR = "0";

  services.udiskie = {
    enable = true;
    settings = {
      program_options.file_manager = "${pkgs.luciole}/bin/luciole";
      device_config = [
        # Never auto-mount encrypted disks or filesystems that commonly fail
        # on a hibernated/dirty Windows or macOS drive.
        {
          is_crypto = true;
          ignore = true;
        }
        {
          id_type = ["ntfs" "ntfs3" "hfs" "hfsplus"];
          ignore = true;
        }
        # Auto-mount any unmounted internal filesystem that UDisks did not mark
        # ignored (ESP/recovery/RAID/LVM/swap stay excluded); removable media
        # keeps udiskie's normal automount handling.
        {
          is_systeminternal = true;
          is_filesystem = true;
          id_usage = "filesystem";
          is_crypto = false;
          is_ignored = false;
          is_mounted = false;
          ignore = false;
          automount = true;
        }
      ];
    };
  };
}
