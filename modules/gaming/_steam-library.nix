{
  config,
  lib,
  pkgs,
  ...
}:

let
  steamapps = "${config.xdg.dataHome}/Steam/steamapps";
  library = "${config.xdg.userDirs.extraConfig.games}/Steam/steamapps";
in
{
  # Steam has no setting for its default library, so steamapps (games, Proton
  # prefixes, shader cache) is symlinked into the games directory. An existing
  # steamapps directory is moved there first.
  home.activation.steamLibraryInGames = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ -L "${steamapps}" ]; then
      if [ "$(readlink "${steamapps}")" != "${library}" ]; then
        warnEcho "steam: ${steamapps} links somewhere else, leaving it unchanged"
      fi
    elif ${pkgs.procps}/bin/pgrep -u "$(id -u)" -x steam > /dev/null; then
      warnEcho "steam: close Steam and rebuild to move its library to ${library}"
    elif [ -d "${steamapps}" ] && [ -n "$(ls -A "${library}" 2> /dev/null)" ]; then
      warnEcho "steam: both ${steamapps} and ${library} have data, merge them by hand"
    else
      run mkdir -p "$(dirname "${steamapps}")" "$(dirname "${library}")"
      if [ -d "${steamapps}" ]; then
        if [ -d "${library}" ]; then
          run rmdir "${library}"
        fi
        run mv "${steamapps}" "${library}"
      else
        run mkdir -p "${library}"
      fi
      run ln -s "${library}" "${steamapps}"
    fi
  '';
}
