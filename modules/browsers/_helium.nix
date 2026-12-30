{ inputs, ... }:

{
  imports = [ inputs.helium.homeModules.default ];

  # Runs in a rootless Podman container. Data: ~/.local/state/helium-container
  services.helium.enable = true;
}
