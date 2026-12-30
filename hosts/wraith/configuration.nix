{ username, ... }:

{
  imports = [
    ../../configuration.nix # Import common config
    ./hardware-configuration.nix
    ./packages.nix # Import host specific packages
    ./graphics.nix # Import graphics/display config
    ./overrides.nix # Import CUDA/feature overrides
    ./drive-mounts.nix # Import for local drive mounts

    # Extra system apps
    ../../system/nixos/opendeck.nix
  ];

  # Idle timeouts in seconds (noctalia): 10m lock / 15m screen off / 30m suspend.
  my.idleTimeouts = {
    lock = 600;
    screenOff = 900;
    suspend = 1800;
  };

  # Wake-on-LAN (magic packet) on the wired NIC, so it can be woken from
  # suspend to SSH in. Global NM default, so it also applies to the
  # auto-created "Wired connection 1" profile. MAC: 04:d4:c4:54:87:75
  networking.networkmanager.settings.connection."ethernet.wake-on-lan" = "magic";

  # Devices that can SSH in.
  users.users.${username}.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILDp+KNXbUwJdMqzAU52ESUCupw5JkHooDtMrZtyZ+O4 termius-ipad"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJ9QcemP2FeTeKIefZs5frM3chadwUoUVqe5JbRf2775 rex@iPad"
  ];

  # The NixOS defaults plus hmac-sha2-256, which Rex for iOS needs to connect.
  services.openssh.settings.Macs = [
    "hmac-sha2-512-etm@openssh.com"
    "hmac-sha2-256-etm@openssh.com"
    "umac-128-etm@openssh.com"
    "hmac-sha2-256"
  ];
}
