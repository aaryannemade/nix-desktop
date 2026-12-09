{ ... }:

{
  # SSH server, enabled on all platforms (NixOS, WSL, nix-darwin).
  services.openssh = {
    enable = true;

    # Nothing in this repo logs in as root over SSH (root has no authorized
    # keys, and admin work goes through `sudo` as the regular user). The
    # NixOS default, "prohibit-password", still accepts root key logins.
    settings.PermitRootLogin = "no";
  };

  # NOTE: sshd hardening (e.g. settings.PasswordAuthentication = false) is
  # system-level and belongs here, NOT in Home Manager. Home Manager's
  # programs.ssh only configures the SSH *client*.
}
