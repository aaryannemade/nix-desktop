{
  lib,
  username,
  ...
}:

{
  imports = [
    ./system
    ./services # Platform-dispatched on-demand services
  ];

  # Shared by every host; override per host where needed.
  time.timeZone = lib.mkDefault "Asia/Calcutta";

  # Clear temporary files on every boot.
  boot.tmp.cleanOnBoot = true;

  nix.settings = {
    trusted-users = [
      username
    ];
    experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  system.stateVersion = "25.05";
}
