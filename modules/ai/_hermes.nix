{
  inputs,
  pkgs,
  ...
}:
{
  # Hermes Desktop (Electron), used purely as a client for the remote gateway at
  # https://hermes.hellish.dev. Only the app is installed; no local hermes
  # services run here.
  home.packages = [
    inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.desktop
  ];
}
