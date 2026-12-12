# Suspend, hibernate and lid/power-key policy.
{
  config,
  lib,
  ...
}: {
  # Resume from the first swap device. Both hosts use a swap partition; a swap
  # file would also need boot.kernelParams resume_offset.
  boot.resumeDevice = lib.mkDefault (
    let
      swaps = config.swapDevices;
    in
      if swaps == []
      then ""
      else (builtins.head swaps).device
  );

  # Short power press suspends; hold it to power off. Closing the lid suspends
  # unless docked, where the external screen is in use.
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchExternalPower = "suspend";
    HandleLidSwitchDocked = "ignore";
    HandlePowerKey = "suspend";
    HandlePowerKeyLongPress = "poweroff";
    HandleSuspendKey = "suspend";
    HandleSuspendKeyLongPress = "poweroff";
    HandleHibernateKey = "hibernate";
    HandleHibernateKeyLongPress = "poweroff";
  };

  # Allow all sleep modes.
  systemd.sleep.settings.Sleep = {
    AllowSuspend = true;
    AllowHibernation = true;
    AllowSuspendThenHibernate = true;
    AllowHybridSleep = true;
  };
}
