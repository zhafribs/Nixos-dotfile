# Primary user, shell, and desktop applications.
{
  config,
  lib,
  pkgs,
  ...
}: {
  config = {
    users.users.${config.my.username} = {
      isNormalUser = true;
      description = config.my.userDescription;
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
      shell = pkgs.fish;
    };

    programs.fish.enable = true;
    programs.firefox.enable = true;
  };
}
