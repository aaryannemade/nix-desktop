{ lib, pkgs, ... }:

let
  # Personal access tokens from OpenBao: kv/nix-desktop/git-cli ->
  # /run/secrets/git-cli/<service>[-burner]-token (see system/shared/secrets.nix).
  secretDir = "/run/secrets/git-cli";

  git = lib.getExe pkgs.git;
  grep = lib.getExe pkgs.gnugrep;
  jq = lib.getExe pkgs.jq;

  # Runs on every invocation. Picks the burner token when any remote of the
  # current repo goes through the burner SSH alias, the same rule as the burner
  # git identity in ./_git-config.nix; otherwise (or outside a repo) main.
  selectToken = service: burnerAlias: ''
    __acct=${service}
    if ${git} config --get-regexp '^remote\..*\.url$' 2>/dev/null | ${grep} -qE '[ @/]${burnerAlias}[:/]'; then
      __acct=${service}-burner
    fi
    __token_file=${secretDir}/$__acct-token
    __token=
    if [ -r "$__token_file" ]; then
      __token=$(<"$__token_file")
    fi
    if [ -z "$__token" ]; then
      echo "${service}: no token in $__token_file, falling back to the CLI's own login" >&2
    fi
  '';

  wrapWithToken =
    {
      pkg,
      bin,
      service,
      burnerAlias,
      useToken,
    }:
    let
      hook = pkgs.writeText "${service}-token.sh" ''
        ${selectToken service burnerAlias}
        if [ -n "$__token" ]; then
        ${useToken}
        fi
        unset __acct __token __token_file
      '';
    in
    pkgs.symlinkJoin {
      name = "${pkg.pname}-with-token-${pkg.version}";
      paths = [ pkg ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/${bin} --run ". ${hook}"
      '';
      meta.mainProgram = bin;
    };
in
{
  home.packages = [
    (wrapWithToken {
      pkg = pkgs.gh;
      bin = "gh";
      service = "gh";
      burnerAlias = "gh-burner";
      useToken = "export GH_TOKEN=$__token";
    })

    (wrapWithToken {
      pkg = pkgs.glab;
      bin = "glab";
      service = "glab";
      burnerAlias = "glab-burner";
      useToken = "export GITLAB_TOKEN=$__token";
    })

    # fj has no token environment variable and only reads
    # $XDG_DATA_HOME/forgejo-cli/keys.json. That directory is linked into the
    # runtime dir (tmpfs) below, and the selected token is written there on
    # every run. The aliases let fj resolve remotes such as git@hell:owner/repo;
    # it cannot parse remotes without a user (hell:owner/repo).
    (wrapWithToken {
      pkg = pkgs.forgejo-cli;
      bin = "fj";
      service = "fj";
      burnerAlias = "hell-fire";
      useToken = ''
        if [ -n "''${XDG_RUNTIME_DIR:-}" ]; then
          (
            umask 077
            mkdir -p "$XDG_RUNTIME_DIR/forgejo-cli"
            ${jq} -n --arg token "$__token" '{
              hosts: { "git.hellish.dev": { type: "Application", token: $token } },
              aliases: { hell: "git.hellish.dev", "hell-fire": "git.hellish.dev" },
              default_ssh: []
            }' > "$XDG_RUNTIME_DIR/forgejo-cli/keys.json.tmp"
            mv -f "$XDG_RUNTIME_DIR/forgejo-cli/keys.json.tmp" "$XDG_RUNTIME_DIR/forgejo-cli/keys.json"
          )
        fi
      '';
    })
  ];

  # %h = home, %t = $XDG_RUNTIME_DIR. Keeps fj's keys.json off the disk.
  systemd.user.tmpfiles.rules = [
    "L+ %h/.local/share/forgejo-cli - - - - %t/forgejo-cli"
  ];
}
