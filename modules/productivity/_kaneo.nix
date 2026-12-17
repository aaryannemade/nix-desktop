{ inputs, pkgs, ... }:

{
  # Kaneo CLI for the self-hosted instance. Sign in once with
  # `kaneo login --api-url https://tasks.hellish.dev` (browser/OIDC).
  home.packages = [ inputs.kaneo-nix.packages.${pkgs.stdenv.hostPlatform.system}.default ];
}
