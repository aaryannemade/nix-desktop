{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    git
    neovim
    nix-output-monitor
    podman-compose
    podman-tui
  ];
}
