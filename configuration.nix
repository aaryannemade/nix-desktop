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

  # Rebuild this host from the checkout in ~/nix-desktop. Build output goes
  # through rom; pipefail keeps nixos-rebuild's exit status (e.g. activation
  # failures rom cannot see). Non-build actions and non-tty output bypass rom.
  programs.zsh.interactiveShellInit = ''
    nixos-rebuild() {
      emulate -L zsh
      setopt pipefail
      local arg
      if [[ -t 1 ]]; then
        for arg in "$@"; do
          case $arg in
            switch|boot|test|build|dry-build|dry-activate|build-vm|build-vm-with-bootloader|build-image)
              command nixos-rebuild "$@" --log-format internal-json |& rom
              return
              ;;
          esac
        done
      fi
      command nixos-rebuild "$@"
    }

    nrs() {
      emulate -L zsh
      setopt pipefail
      sudo -v || return
      sudo nixos-rebuild switch --flake ~/nix-desktop#${hostname} --log-format internal-json "$@" |& rom
    }
  '';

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
