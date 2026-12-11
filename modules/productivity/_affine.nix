{ inputs, pkgs, ... }:

{
  home.packages = [
    inputs.affine.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
