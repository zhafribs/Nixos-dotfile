# CLI quality-of-life: shell, prompt, search, cd, git, direnv, USB automount.
{
  config,
  pkgs,
  local,
  ...
}: {
  programs = {
    fish = {
      enable = true;
      generateCompletions = true;

      shellAliases = {
        cat = "bat";
        top = "btop";
        rebuild = "bash ~/nixos-btw/activate.sh";
        update = "nix flake update --flake ~/nixos-btw && bash ~/nixos-btw/activate.sh";
        push = "bash ~/nixos-btw/scripts/git-sync.sh";
      };

      interactiveShellInit = ''
        set -g fish_greeting ""
        # Background it; the packages module shells out to nix-store (~0.3s),
        # so the prompt should not wait for the banner.
        fastfetch &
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

  home.packages = [pkgs.fd];

  # zoxide's startup doctor warns about its own fish init order; the hook works.
  home.sessionVariables._ZO_DOCTOR = "0";

  services.udiskie = {
    enable = true;
    settings.program_options.file_manager = "${pkgs.kdePackages.dolphin}/bin/dolphin";
  };
}
