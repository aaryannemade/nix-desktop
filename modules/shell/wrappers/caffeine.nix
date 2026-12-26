{ pkgs, ... }:

{
  home.packages = [
    # Toggle noctalia's caffeine (idle inhibitor), e.g. before leaving an SSH
    # session running. Over SSH WAYLAND_DISPLAY is unset, so point the client
    # at whichever noctalia IPC socket exists (noctalia-<display>.sock).
    # noctalia is deliberately not a runtimeInput: it only exists on hosts
    # running the desktop, so it's looked up on PATH at runtime.
    (pkgs.writeShellApplication {
      name = "caffeine";
      text = ''
        case "''${1:-}" in
          -e | --enable | on) cmd=caffeine-enable ;;
          -d | --disable | off) cmd=caffeine-disable ;;
          -t | --toggle) cmd=caffeine-toggle ;;
          *)
            echo "usage: caffeine --enable|--disable|--toggle" >&2
            exit 1
            ;;
        esac

        command -v noctalia >/dev/null || {
          echo "caffeine: noctalia not found" >&2
          exit 1
        }

        display=''${WAYLAND_DISPLAY:-}
        if [[ -z "$display" ]]; then
          shopt -s nullglob
          socks=("''${XDG_RUNTIME_DIR:-/tmp}"/noctalia-wayland-*.sock)
          ((''${#socks[@]})) || {
            echo "caffeine: noctalia is not running" >&2
            exit 1
          }
          display=''${socks[0]##*/noctalia-}
          display=''${display%.sock}
        fi

        WAYLAND_DISPLAY=$display exec noctalia msg "$cmd"
      '';
    })
  ];
}
