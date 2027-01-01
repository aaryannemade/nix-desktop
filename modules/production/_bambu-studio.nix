{ inputs, ... }:
{
  imports = [ inputs.bambu-studio.homeModules.default ];

  services.bambu-studio = {
    enable = true;
  };
}
