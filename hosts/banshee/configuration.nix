{ ... }:

{
  imports = [
    ../../configuration.nix # Import common config
    ./overrides.nix # Import CUDA/feature overrides
  ];
}
