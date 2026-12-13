{ pkgs, ... }:

{
  home.packages = with pkgs; [
    gh
    glab
    fj
  ];
}
