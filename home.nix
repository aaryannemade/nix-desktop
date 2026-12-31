{
  config,
  lib,
  import-tree,
  username,
  platform,
  homeDirectory,
  ...
}:

{
  imports = [
    (import-tree ./modules)
  ];

  home = {

    username = username;
    homeDirectory = homeDirectory;
    stateVersion = "25.05";
  };

  # Create standard home directories on activation.
  xdg = lib.mkIf (platform != "darwin") {
    userDirs = {
      enable = true;
      setSessionVariables = false;
      createDirectories = true;
      extraConfig = {
        games = "${config.home.homeDirectory}/Games";
        screenshots = "${config.home.homeDirectory}/Pictures/screenshots";
        screenrecordings = "${config.home.homeDirectory}/Videos/screenrecordings";
        trash = "${config.home.homeDirectory}/Trash";
      };
    };
  };
}
