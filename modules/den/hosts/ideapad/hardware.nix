{
  den.aspects.ideapad-hardware = {
    persist.directories = [
      "/var/lib/bluetooth"
      "/var/lib/fwupd"
      "/var/lib/upower"
    ];

    nixos =
      { pkgs, ... }:
      {
        hardware.bluetooth = {
          enable = true;
          powerOnBoot = false;
        };
        environment = {
          enableAllTerminfo = true;
          sessionVariables.LIBVA_DRIVER_NAME = "radeonsi";
        };
        services = {
          fwupd.enable = true;
          upower = {
            enable = true;
            criticalPowerAction = "PowerOff";
          };
        };
        zramSwap = {
          enable = true;
          memoryPercent = 100;
        };
        boot = {
          kernel.sysctl = {
            "vm.swappiness" = 180;
            "vm.watermark_boost_factor" = 0;
            "vm.watermark_scale_factor" = 125;
            "vm.page-cluster" = 0;
          };
          kernelPackages = pkgs.linuxPackages_latest;
          kernelParams = [
            "amdgpu.dcdebugmask=0x10"
            "amdgpu.sg_display=0"
          ];
          kernelModules = [ "ideapad_laptop" ];
        };

        services.logind.settings.Login = {
          HandleLidSwitch = "ignore";
          HandleLidSwitchExternalPower = "ignore";
          HandleLidSwitchDocked = "ignore";
          IdleAction = "ignore";
        };
        systemd.targets = {
          sleep.enable = false;
          suspend.enable = false;
          hibernate.enable = false;
          hybrid-sleep.enable = false;
        };
        systemd.tmpfiles.rules = [
          "w /sys/bus/platform/drivers/ideapad_acpi/VPC2004:00/conservation_mode - - - - 1"
        ];
      };
  };
}
