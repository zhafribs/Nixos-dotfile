# Minimal stage-1 system for fresh installs (`install.sh --fresh --minimal`).
# Boots with the same Limine/Secure Boot setup as the full config; after the
# first reboot run `bash ~/nixos-btw/activate.sh` to build the full system.
{
  config,
  pkgs,
  ...
}: {
  imports = [
    ./options.nix
    ./hardware/options.nix
    ./system/boot.nix
  ];

  config = {
    networking.networkmanager.enable = true;
    time.timeZone = config.my.timeZone;
    console.keyMap = config.my.keyboardLayout;
    documentation.enable = false;

    users.users.${config.my.username} = {
      isNormalUser = true;
      description = config.my.userDescription;
      extraGroups = ["networkmanager" "wheel"];
    };

    environment.systemPackages = with pkgs; [
      git
      curl
    ];

    nix.settings = {
      experimental-features = ["nix-command" "flakes"];
      trusted-users = ["root" config.my.username];
      download-buffer-size = 268435456;

      # Same caches as modules/system/nix.nix so the stage-2 rebuild on the
      # installed system downloads the desktop closure instead of compiling it.
      extra-substituters = [
        "https://noctalia.cachix.org"
        "https://zhafribs.cachix.org"
      ];
      extra-trusted-public-keys = [
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        "zhafribs.cachix.org-1:+F+tSZIUyRiT0Voa/nRTTpDE357As8soTg5GEQ9alGY="
      ];
    };
  };
}
