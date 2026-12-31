{ config, inputs, ... }:

{
  imports = [ inputs.blender.homeModules.default ];

  services.blender = {
    enable = true;
    cyclesDevice = "OPTIX";
  };

  my.opencode.mcp.blender = {
    type = "local";
    command = [ config.services.blender.mcp.command ];
    timeout = {
      catalog = 60000;
      execution = 600000;
    };
  };
}
