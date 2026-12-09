{
  config,
  inputs,
  lib,
  pkgs,
  username,
  ...
}:

let
  # OpenBao Agent: mirrors every secret under kv/nix-desktop/ (root namespace)
  # into /run/secrets/<secret>/<key>, so what the desktops receive is decided in
  # OpenBao (policy nix-desktop), not in this repository. Adapted from
  # ~/Projects/homelab/nix-server/services/openbao-agent.nix.
  # Files belong to the user, since home-manager programs consume them. A
  # secret's custom metadata `uid` / `gid` override the owner. Each file is
  # first created empty, so the mode is 0400 before any secret is written.
  baoUser = username;
  baoGroup = config.users.users.${username}.group;
  baoMirror = ''
    {{- range $name := secrets "kv/metadata/nix-desktop/" }}
    {{- if not (regexMatch "/$" $name) }}
    {{- $uid := "${baoUser}" }}{{ $gid := "${baoGroup}" }}
    {{- with (secret (printf "kv/metadata/nix-desktop/%s" $name)).Data.custom_metadata }}
    {{- with index . "uid" }}{{ $uid = . }}{{ end }}
    {{- with index . "gid" }}{{ $gid = . }}{{ end }}
    {{- end }}
    {{- range $key, $value := (secret (printf "kv/data/nix-desktop/%s" $name)).Data.data }}
    {{- $path := printf "/run/secrets/%s/%s" $name $key }}
    {{- "" | writeToFile $path $uid $gid "0400" }}
    {{- $value | writeToFile $path $uid $gid "0400" }}
    {{- end }}
    {{- end }}
    {{- end }}
  '';

  baoAgentConfig = (pkgs.formats.json { }).generate "openbao-agent.json" {
    vault.address = "https://secrets.hellish.dev";

    # Root namespace: no `namespace`, unlike the servers (homelab).
    auto_auth.method = [
      {
        type = "approle";
        # Written by baoSplitApprole on every start; the agent deletes the
        # secret ID file once it has read it.
        config = {
          role_id_file_path = "/run/openbao-agent/role-id";
          secret_id_file_path = "/run/openbao-agent/secret-id";
        };
      }
    ];

    # The secrets are written by writeToFile above; this output is empty.
    template = [
      {
        contents = baoMirror;
        destination = "/run/openbao-agent/rendered";
        backup = false;
      }
    ];
  };

  # The agent needs the two IDs as separate files.
  baoSplitApprole = pkgs.writeShellScript "openbao-agent-approle" ''
    set -eu
    umask 077
    role_id= secret_id=
    while IFS='=' read -r key value || [ -n "$key" ]; do
      case "$key" in
        ROLE_ID) role_id=$value ;;
        SECRET_ID) secret_id=$value ;;
      esac
    done < ${config.age.secrets.openbao-approle.path}
    printf '%s' "''${role_id:?ROLE_ID missing}" > /run/openbao-agent/role-id
    printf '%s' "''${secret_id:?SECRET_ID missing}" > /run/openbao-agent/secret-id
  '';

  # Agenix decrypts during activation, which would normally make the entire
  # switch fail when a new host is not a recipient yet. Preserve normal
  # decryption when possible, but install an empty placeholder when it fails.
  # Consumers keep their stable age.secrets.<name>.path and fail only when the
  # unavailable credential is actually used. New secrets inherit this behavior
  # automatically without per-secret or per-consumer conditions.
  ageWithPlaceholderFallback = pkgs.writeShellScript "age-with-placeholder-fallback" ''
    output=""
    expect_output=false

    for arg in "$@"; do
      if $expect_output; then
        output="$arg"
        expect_output=false
        continue
      fi

      case "$arg" in
        -o|--output)
          expect_output=true
          ;;
        --output=*)
          output="''${arg#--output=}"
          ;;
      esac
    done

    if ${pkgs.age}/bin/age "$@"; then
      exit 0
    fi

    if [ -z "$output" ]; then
      echo "[agenix] ERROR: decryption failed and no output path was provided" >&2
      exit 1
    fi

    echo "[agenix] WARNING: decryption failed; installing an empty placeholder at $output" >&2
    rm -f -- "$output"
    : > "$output"
  '';
in
{
  environment.systemPackages = [ inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default ];

  age.ageBin = "${ageWithPlaceholderFallback}";

  # Decrypted at activation (tmpfs, never in store/git). Owned by the user so
  # opencode (home-manager) can read it. The consumer references the resolved
  # path via osConfig.age.secrets.deepseek-api.path (see modules/ai/_opencode.nix),
  # so this stays platform-agnostic.
  #
  # NOTE: the agenix MODULE is imported per-platform in hosts/default.nix
  # (agenix.nixosModules.default for NixOS/WSL; agenix.darwinModules.default
  # for a future macOS host). This declaration itself is shared.
  age.secrets.deepseek-api = {
    file = ../../secrets/deepseek-api.age;
    owner = username;
    mode = "0400";
  };

  age.secrets.opencode-api = {
    file = ../../secrets/opencode-api.age;
    owner = username;
    mode = "0400";
  };

  age.secrets.openrouter-api = {
    file = ../../secrets/openrouter-api.age;
    owner = username;
    mode = "0400";
  };

  age.secrets.minimax-api = {
    file = ../../secrets/minimax-api.age;
    owner = username;
    mode = "0400";
  };

  age.secrets.ag-api = {
    file = ../../secrets/ag-api.age;
    owner = username;
    mode = "0400";
  };

  # Git identity as a gitconfig fragment ([user] name/email), pulled in via
  # programs.git.includes in modules/development/_git-config.nix.
  age.secrets.git-identity = {
    file = ../../secrets/git-identity.age;
    owner = username;
    mode = "0400";
  };

  age.secrets.git-identity-burner = {
    file = ../../secrets/git-identity-burner.age;
    owner = username;
    mode = "0400";
  };

  # Git SSH auth keys. Consumed by Home Manager's programs.ssh (see
  # modules/development/_git-config.nix) via osConfig.age.secrets.<name>.path.
  # Mode 0600 is required: ssh refuses to use a private key with looser perms.
  age.secrets.git = {
    file = ../../secrets/git.age;
    owner = username;
    mode = "0600";
  };

  age.secrets.git-burner = {
    file = ../../secrets/git-burner.age;
    owner = username;
    mode = "0600";
  };

  age.secrets.git-snehal = {
    file = ../../secrets/git-snehal.age;
    owner = username;
    mode = "0600";
  };

  age.secrets.nerv-centr = {
    file = ../../secrets/nerv-centr.age;
    owner = username;
    mode = "0600";
  };

  age.secrets.pwnagotchi = {
    file = ../../secrets/pwnagotchi.age;
    owner = username;
    mode = "0600";
  };

  # AppRole login shared by every host (auth/approle/role/nix-desktop), two lines:
  #   ROLE_ID=<role id>
  #   SECRET_ID=<secret id>
  age.secrets.openbao-approle.file = ../../secrets/openbao-nix-desktop-approle.age;

  systemd.tmpfiles.rules = [ "d /run/secrets 0755 root root -" ];

  # Unlike the servers, no network-online.target and no wait for the first
  # render: a desktop or laptop may boot offline, and the agent keeps retrying
  # in the background instead of holding up boot.
  systemd.services.openbao-agent = {
    description = "OpenBao Agent: mirror kv/nix-desktop/ secrets into /run/secrets";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    restartTriggers = [ baoAgentConfig ];

    # Without HOME, bao shells out to `sh` to find it, and services have no sh.
    environment.HOME = "/var/empty";

    serviceConfig = {
      ExecStartPre = baoSplitApprole;
      ExecStart = "${lib.getExe' pkgs.openbao "bao"} agent -config ${baoAgentConfig}";
      ExecReload = "${pkgs.coreutils}/bin/kill -SIGHUP $MAINPID";
      KillSignal = "SIGINT";
      Restart = "on-failure";
      RestartSec = 10;
      RuntimeDirectory = "openbao-agent";
      # Secret directories must stay traversable by the user.
      UMask = "0022";

      # Root only to hand files to the user; nothing else is writable.
      CapabilityBoundingSet = [
        "CAP_CHOWN"
        "CAP_DAC_OVERRIDE"
        "CAP_FOWNER"
      ];
      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectHome = true;
      ProtectSystem = "strict";
      ReadWritePaths = [ "/run/secrets" ];
    };
  };
}
