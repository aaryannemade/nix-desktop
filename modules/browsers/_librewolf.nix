{ inputs, ... }:

{
  imports = [ inputs.librewolf.homeModules.default ];

  # Runs in a rootless Podman container. Data: ~/.local/state/librewolf-container
  services.librewolf = {
    enable = true;

    vpn = {
      wireguardKeyFile = "/run/secrets/network/protonvpn-wg";
      default = "de#14";
    };
  };

  home.sessionVariables.BROWSER = "librewolf";

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = [ "librewolf.desktop" ];
      "text/xml" = [ "librewolf.desktop" ];
      "application/xhtml+xml" = [ "librewolf.desktop" ];
      "application/xml" = [ "librewolf.desktop" ];
      "x-scheme-handler/http" = [ "librewolf.desktop" ];
      "x-scheme-handler/https" = [ "librewolf.desktop" ];
      "x-scheme-handler/about" = [ "librewolf.desktop" ];
      "x-scheme-handler/unknown" = [ "librewolf.desktop" ];
    };
  };
}
