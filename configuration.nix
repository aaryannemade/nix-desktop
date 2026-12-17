{
  lib,
  hostname,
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

  # Rebuild this host from the checkout in ~/nix-desktop.
  programs.zsh.shellAliases.nrs = "nh os switch --accept-flake-config ~/nix-desktop#${hostname}";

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
