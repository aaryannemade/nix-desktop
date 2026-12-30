{
  config,
  ...
}:

# Host hardware/driver config only. CUDA userspace features (cuda_* unfree,
# btop/blender/obs overrides, caches, ollama-cuda) and the btop iGPU perf wrapper
# live in ./overrides.nix.
{
  # NVIDIA driver unfree allowances belong with the GPU hardware config.
  my.unfreePackages = [
    "nvidia-x11"
    "nvidia-settings"
  ];

  boot.blacklistedKernelModules = [ "nouveau" ];

  services.xserver = {
    videoDrivers = [
      "modesetting"
      "nvidia"
    ];
  };

  hardware.graphics.enable = true;

  hardware.graphics.enable32Bit = true;

  hardware.nvidia = {
    modesetting.enable = true;

    powerManagement.enable = true;
    powerManagement.finegrained = false;
    # Defaults to true on 595+ open modules. Use the classic nvidia-sleep.sh
    # systemd services instead (VT switch around suspend), so mango fully
    # re-acquires and re-modesets every output on resume; with the kernel
    # notifiers a monitor intermittently stayed dark ("Failed to disable CRTC").
    powerManagement.kernelSuspendNotifier = false;
    # The option above only leaves the parameter unset, and drivers newer than
    # 595 turn the notifiers on by default.
    moduleParams.nvidia.NVreg_UseKernelSuspendNotifiers = 0;

    # The GPU firmware (GSP) hangs on resume with 620.85.02 (Xid 119), leaving
    # the monitors dark until a reboot. Only the closed module can run without it.
    # https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1371
    open = false;
    moduleParams.nvidia.NVreg_EnableGpuFirmware = 0;
    nvidiaSettings = true;

    # Latest stable (production) branch from the kernel package set, i.e. the
    # nix-cachyos-kernel flake's nixpkgs pin (see system/nixos/kernel.nix), so
    # the version moves with that input. Falls back to `latest` if that package
    # set ever stops providing `stable`.
    package =
      let
        nvidiaPackages = config.boot.kernelPackages.nvidiaPackages;
      in
      nvidiaPackages.stable or nvidiaPackages.latest;
  };

}
