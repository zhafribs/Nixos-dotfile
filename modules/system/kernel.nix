# Kernel policy and boot-menu fallbacks.
{
  config,
  lib,
  pkgs,
  ...
}: let
  kernelPackages = {
    lts = pkgs.linuxPackages;
    stable = pkgs.linuxPackages_latest;
  };

  kernelLabels = {
    lts = "LTS";
    stable = "Stable";
  };

  kernelPolicies = {
    normal = {
      default = "stable";
      fallbacks = ["lts"];
    };
    old = {
      default = "lts";
      fallbacks = [];
    };
  };

  policy = kernelPolicies.${config.my.kernelPolicy};
in {
  config = {
    boot.kernelPackages = kernelPackages.${policy.default};

    # Full SysRq: a frozen session can still sync and reboot with
    # Alt+SysRq+E,I,S,U,B instead of a hard power-off that corrupts the disks.
    boot.kernel.sysctl = {
      "kernel.sysrq" = 1;

      # Freeze diagnostics: print all CPU stacks on lockups, and reboot after
      # a panic/lockup so the previous boot's journal survives on disk.
      "kernel.panic" = 15;
      "kernel.panic_on_oops" = 1;
      "kernel.softlockup_panic" = 1;
      "kernel.hardlockup_panic" = 1;
      "kernel.softlockup_all_cpu_backtrace" = 1;
      "kernel.hardlockup_all_cpu_backtrace" = 1;
      "kernel.hung_task_all_cpu_backtrace" = 1;
    };

    system.nixos.tags = lib.mkDefault [kernelLabels.${policy.default}];

    # Limine always labels the base entry "Default"; these are the named
    # fallbacks shown under each generation.
    specialisation = lib.listToAttrs (map (name:
      lib.nameValuePair kernelLabels.${name} {
        configuration = {
          system.nixos.tags = lib.mkForce [kernelLabels.${name}];
          boot.kernelPackages = lib.mkForce kernelPackages.${name};
        };
      })
    policy.fallbacks);
  };
}
