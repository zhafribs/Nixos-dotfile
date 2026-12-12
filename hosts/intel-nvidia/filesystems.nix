# Extra disks for the desktop.
#
# The 2TB SATA Steam/Game SSD. `nofail` keeps the boot working if the disk is
# missing; `noatime` avoids write churn on the game library. `x-gvfs-show`
# keeps the mounted volume visible in GVfs file managers (Luciole) instead of
# hiding it because it is already mounted at a system path.
#
# After the first mount, make the filesystem root writable by the user:
#   sudo chown zhafrisbs:users /mnt/games
{...}: {
  fileSystems."/mnt/games" = {
    device = "/dev/disk/by-uuid/d1d56aa4-d258-4833-98e1-72cc1b512eb7";
    fsType = "ext4";
    options = ["nofail" "noatime" "x-gvfs-show" "x-gvfs-name=Games"];
  };
}
