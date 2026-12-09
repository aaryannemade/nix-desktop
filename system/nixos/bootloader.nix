{ ... }:

{
  boot.loader = {
    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot";
    };

    grub = {
      enable = true;
      efiSupport = true;
      device = "nodev";
      configurationLimit = 5;
      copyKernels = false;
      useOSProber = true;
    };
  };

  # nixos-rebuild runs switch-to-configuration in this transient unit and, with
  # systemd >= 261, echoes its journal (os-prober's `logger` debug lines included).
  systemd.services.nixos-rebuild-switch-to-configuration = {
    overrideStrategy = "asDropin";
    enableDefaultPath = false;
    environment.OS_PROBER_DISABLE_DEBUG = "1";
  };
}
