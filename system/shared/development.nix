{ pkgs, homeDirectory, ... }:

{
  environment.systemPackages = with pkgs; [
    git
    neovim
    nix-output-monitor
    podman-compose
    podman-tui
  ];

  # nh.clean stays off: nix.gc in garbage-collection.nix already handles cleanup.
  programs.nh = {
    enable = true;
    flake = "${homeDirectory}/nix-desktop";
  };

  # Binary cache for devenv, so `devenv shell` fetches its tooling instead of
  # building it. Also set at system level because flake nixConfig only applies
  # to interactive nix commands.
  nix.settings = {
    substituters = [ "https://devenv.cachix.org" ];
    trusted-public-keys = [
      "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
    ];
  };
}
