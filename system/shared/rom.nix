{
  config,
  lib,
  pkgs,
  unstablePkgs,
  ...
}:

# rom (https://github.com/manic-systems/rom) shown for interactive nix and
# nixos-rebuild runs. The wrappers below shadow both binaries on PATH, so they
# also apply under sudo. They hand off to the real binary untouched when
# stdout/stderr is not a terminal, for unsupported subcommands, when
# --log-format/--help is given, or when NO_ROM is set (e.g. `NO_ROM=1 nix ...`).
# ROM_WRAPPER_ACTIVE marks processes already being monitored, so nested calls
# (nixos-rebuild running nix) never go through rom twice.
let
  # Unstable tracks rom releases; stable lags behind.
  romPkg = unstablePkgs.rom;
  rom = lib.getExe romPkg;
  awk = lib.getExe pkgs.gawk;
  true' = lib.getExe' pkgs.coreutils "true";
  realNix = lib.getExe' config.nix.package "nix";
  realNixosRebuild = lib.getExe' config.system.build.nixos-rebuild "nixos-rebuild";

  # Nix's own records (@nix) go to rom untouched, except the "Using saved
  # setting" notices. With -v activate=1, routine nixos-rebuild and activation
  # messages are dropped too, including the switch-to-configuration unit's
  # journal (systemd-run, GRUB, os-prober). Apart from the fixed os-prober
  # notice, lines mentioning a warning, error or failure are always kept.
  quietFilter = pkgs.writeText "rom-quiet.awk" ''
    /^@nix / {
      if ($0 ~ /"action":"msg"/ && $0 ~ /"msg":"Using saved setting for /) next
      print; fflush(); next
    }
    !activate { print; fflush(); next }
    /^Warning: os-prober will be executed to detect other bootable partitions\.$/ { next }
    /^Its output will be used to detect bootable binaries on them and create new boot entries\.$/ { next }
    /^lsblk: \/dev\/mapper\/.*: No such file or directory$/ { next }
    tolower($0) ~ /warn|error|fail/ { print; fflush(); next }
    /^(building the system configuration|activating the configuration|setting up \/etc|reloading user units for |restarting sysinit-reactivation\.target|Using saved setting |Checking switch inhibitors|Done\. The new configuration is )/ { next }
    /^(Starting|Started) \[systemd-run\] / { next }
    /^nixos-rebuild-switch-to-configuration\.service: (Deactivated successfully\.|Consumed .*)$/ { next }
    /^(switching to|finished switching to) system configuration / { next }
    /^updating GRUB 2 menu\.\.\.$/ { next }
    /^Found .* on \/dev\// { next }
    /^result: \/dev\// { next }
    /^appears to be an automatic reference taken from another menu\.lst$/ { next }
    /^(stopping|starting|restarting|reloading) the following (user )?units: / { next }
    /^(the following new units were started|NOT restarting the following changed units): / { next }
    /^\[agenix\] / { next }
    /^decrypting '.*' to '.*'\.\.\.$/ { next }
    { print; fflush() }
  '';

  # Exit with the monitored command's status, falling back to rom's.
  exitWith = ''
    exit_with() {
      local s
      for s in "$@"; do
        if [[ $s -ne 0 ]]; then exit "$s"; fi
      done
      exit 0
    }
  '';

  nixosRebuildWrapper = pkgs.writeShellApplication {
    name = "nixos-rebuild";
    text = ''
      real=${realNixosRebuild}
      ${exitWith}

      if [[ -n ''${NO_ROM:-} || -n ''${ROM_WRAPPER_ACTIVE:-} ]] || ! [[ -t 1 && -t 2 ]]; then
        exec "$real" "$@"
      fi

      action=""
      use_sudo=""
      remote=""
      for arg in "$@"; do
        case $arg in
          --log-format | --log-format=* | -h | --help) exec "$real" "$@" ;;
          --sudo | --use-remote-sudo) use_sudo=1 ;;
          --target-host | --target-host=*) remote=1 ;;
          switch | boot | test | build | dry-build | dry-activate | build-vm | build-vm-with-bootloader | build-image)
            if [[ -z $action ]]; then action=$arg; fi
            ;;
        esac
      done
      if [[ -z $action ]]; then
        exec "$real" "$@"
      fi

      # Ask for the sudo password before rom takes over the terminal.
      if [[ -n $use_sudo && -z $remote && $EUID -ne 0 ]]; then
        sudo -v
      fi

      activate=0
      case $action in
        switch | boot | test) activate=1 ;;
      esac

      set +e
      ROM_WRAPPER_ACTIVE=1 "$real" --log-format internal-json "$@" 2>&1 \
        | ${awk} -v activate="$activate" -f ${quietFilter} \
        | ${rom} --log-lines=0
      exit_with "''${PIPESTATUS[@]}"
    '';
  };

  nixWrapper = pkgs.writeShellApplication {
    name = "nix";
    text = ''
      real=${realNix}
      ${exitWith}

      if [[ -n ''${NO_ROM:-} || -n ''${ROM_WRAPPER_ACTIVE:-} ]] || ! [[ -t 1 && -t 2 ]]; then
        exec "$real" "$@"
      fi

      args=("$@")
      sub=""
      sub_i=-1
      i=0
      while ((i < ''${#args[@]})); do
        case ''${args[i]} in
          --) break ;;
          --log-format | --log-format=* | -h | --help | --version) exec "$real" "$@" ;;
          --option) i=$((i + 3)) && continue ;;
          --experimental-features | --extra-experimental-features) i=$((i + 2)) && continue ;;
          -*) ;;
          *)
            if [[ -z $sub ]]; then
              sub=''${args[i]}
              sub_i=$i
            fi
            ;;
        esac
        i=$((i + 1))
      done

      # Builds or evaluates, then exits: rom draws while it runs, and stdout is
      # held back until rom is done so the redraw cannot overwrite results.
      pipe_through_rom() {
        local out
        out=$(mktemp -t nix-rom.XXXXXX)
        trap 'rm -f "$out"' EXIT
        set +e
        ROM_WRAPPER_ACTIVE=1 "$real" --log-format internal-json "$@" 2>&1 >"$out" \
          | ${awk} -f ${quietFilter} \
          | ${rom}
        local -a status=("''${PIPESTATUS[@]}")
        cat "$out"
        exit_with "''${status[@]}"
      }

      # Realise what the command needs under rom, then run the real command
      # with the terminal untouched (dev shells and programs stay interactive).
      prebuild() {
        set +e
        ROM_WRAPPER_ACTIVE=1 "$real" --log-format internal-json "$@" 2>&1 >/dev/null \
          | ${awk} -f ${quietFilter} \
          | ${rom}
        local -a status=("''${PIPESTATUS[@]}")
        set -e
        local s
        for s in "''${status[@]}"; do
          if [[ $s -ne 0 ]]; then exit_with "''${status[@]}"; fi
        done
      }

      # Arguments before --command/-c (or --), with the subcommand replaced.
      # Flags listed in `drop` (with their value counts) are left out.
      declare -A drop=()
      leading_args() {
        local replacement=$1 j=0 a skip=0
        shift
        lead=()
        for a in "''${args[@]}"; do
          if ((skip > 0)); then
            skip=$((skip - 1))
          elif [[ $a == --command || $a == -c || $a == -- ]]; then
            break
          elif ((j == sub_i)); then
            read -ra repl <<<"$replacement"
            lead+=("''${repl[@]}")
          elif [[ -n ''${drop[$a]:-} ]]; then
            skip=''${drop[$a]}
          else
            lead+=("$a")
          fi
          j=$((j + 1))
        done
      }

      case $sub in
        build | eval | flake | profile | path-info | copy | print-dev-env | search | why-depends | bundle)
          pipe_through_rom "$@"
          ;;
        develop)
          for a in "$@"; do
            case $a in
              --command | -c | --) break ;;
              --phase | --unpack | --configure | --build | --check | --install | --installcheck) exec "$real" "$@" ;;
            esac
          done
          # print-dev-env builds the same environment without running shellHook.
          drop=([-i]=0 [--ignore-env]=0 [--ignore-environment]=0
            [-k]=1 [--keep]=1 [--keep-env-var]=1
            [-u]=1 [--unset]=1 [--unset-env-var]=1
            [-s]=2 [--set-env-var]=2 [--redirect]=2)
          leading_args print-dev-env
          prebuild "''${lead[@]}"
          exec "$real" "$@"
          ;;
        shell)
          leading_args shell
          prebuild "''${lead[@]}" --command ${true'}
          exec "$real" "$@"
          ;;
        run)
          # Only prebuild when the installable is a buildable derivation; flake
          # apps without a matching package go straight to nix.
          leading_args "path-info --derivation"
          if ROM_WRAPPER_ACTIVE=1 "$real" "''${lead[@]}" >/dev/null 2>&1; then
            leading_args "build --no-link"
            prebuild "''${lead[@]}"
          fi
          exec "$real" "$@"
          ;;
        *)
          exec "$real" "$@"
          ;;
      esac
    '';
  };
in
{
  environment.systemPackages = [
    romPkg
    (lib.hiPrio nixosRebuildWrapper)
    (lib.hiPrio nixWrapper)
  ];
}
