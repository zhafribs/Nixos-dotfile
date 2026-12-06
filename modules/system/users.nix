# Primary user, shell, and desktop applications.
{
  config,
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
        "i2c"
        "video"
      ];
      shell = pkgs.fish;
    };

    programs.fish.enable = true;
    programs.firefox.enable = true;
  };
}
