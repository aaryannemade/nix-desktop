{ lib, platform, ... }:

{
  imports = [
    # shared (all platforms)
  ]
  ++ lib.optionals (platform == "nixos") [
    ./_gamescope.nix
    ./_heroic-launcher.nix
    ./_mangohud.nix
    ./_proton.nix
    ./_steam-library.nix
  ]
  ++ lib.optionals (platform == "wsl") [
  ]
  ++ lib.optionals (platform == "darwin") [
  ];
}
