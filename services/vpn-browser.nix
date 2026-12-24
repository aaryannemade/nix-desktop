{ inputs, ... }:

{
  imports = [ inputs.vpn-browser.nixosModules.default ];

  services.vpn-browser = {
    wireguardKeyFile = "/run/secrets/network/protonvpn-wg";
    default = "de#14";
  };
}
