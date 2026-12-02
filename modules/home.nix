# home-manager: declarative app configs / dotfiles.
#
# The app configs themselves live in ../home (outside the Nix store), so you
# can edit them normally (or let the app write them) and still keep them in the
# repo. They are symlinked into ~/.config by home-manager.
{
  config,
  lib,
  pkgs,
  ...
}: {
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;

    # If a real file/dir already exists where home-manager wants to create a
    # link, keep a copy as "<name>.hm-backup" instead of failing.
    backupFileExtension = "hm-backup";

    users.${config.my.username} = import ../home;
  };
}
