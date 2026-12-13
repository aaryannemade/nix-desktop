{ pkgs, hostname, ... }:

{
  environment.shells = with pkgs; [ zsh ];
  programs.zsh.enable = true;

  # Rebuild this host from the checkout in ~/nix-desktop. Output goes through
  # rom via the nixos-rebuild wrapper in ./rom.nix.
  programs.zsh.shellAliases.nrs = "sudo nixos-rebuild switch --flake ~/nix-desktop#${hostname}";
}
