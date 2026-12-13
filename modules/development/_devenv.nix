{ pkgs, ... }:

# devenv (https://devenv.sh): per-project development environments.
#
# - `devenv` CLI for `devenv init`, `devenv shell` and `devenv up`.
# - direnv + nix-direnv so a project's `.envrc` (`use devenv`) activates its
#   environment on `cd`. The zsh hook comes from Home Manager's zsh integration.
# - The devenv binary cache is configured in system/shared/development.nix.
{
  home.packages = [ pkgs.devenv ];

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
}
