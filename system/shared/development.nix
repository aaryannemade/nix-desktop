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
}
