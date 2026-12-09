{ osConfig, ... }:

{
  programs.git = {
    enable = true;
    lfs.enable = true;

    # user.name / user.email come from an agenix-decrypted gitconfig fragment
    # (see secrets/git-identity.age); git has no way to read a single value
    # from a file, so the whole [user] section is included instead.
    #
    # Repos whose remote goes through a burner SSH alias (gh-burner /
    # glab-burner below) get the burner identity instead. Included after the
    # default so it wins. Any other repo can opt in manually with:
    #   git config include.path /run/agenix/git-identity-burner
    includes = [
      { path = osConfig.age.secrets.git-identity.path; }
    ]
    ++
      map
        (host: {
          path = osConfig.age.secrets.git-identity-burner.path;
          condition = "hasconfig:remote.*.url:git@${host}:*/**";
        })
        [
          "gh-burner"
          "glab-burner"
          "hell-fire"
        ];

    settings = {
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
    };
  };

  # SSH host aliases for multi-account git auth. Each alias points at the real
  # host and selects the shared main or burner key from OpenBao
  # (kv/nix-desktop/git/<account>, key `ssh`). Clone or
  # set remotes with the alias, e.g. `git@gh:owner/repo.git`.
  #
  # identitiesOnly = true stops ssh from offering other keys in the agent first,
  # which otherwise causes "too many auth failures" against GitHub/GitLab.
  programs.ssh.settings = {
    gh = {
      hostname = "github.com";
      user = "git";
      identityFile = "/run/secrets/git/main/ssh";
      identitiesOnly = true;
    };
    gh-burner = {
      hostname = "github.com";
      user = "git";
      identityFile = "/run/secrets/git/burner/ssh";
      identitiesOnly = true;
    };
    glab = {
      hostname = "gitlab.com";
      user = "git";
      identityFile = "/run/secrets/git/main/ssh";
      identitiesOnly = true;
    };
    glab-burner = {
      hostname = "gitlab.com";
      user = "git";
      identityFile = "/run/secrets/git/burner/ssh";
      identitiesOnly = true;
    };
    hell = {
      hostname = "git.hellish.dev";
      user = "git";
      identityFile = "/run/secrets/git/main/ssh";
      identitiesOnly = true;
    };
    hell-fire = {
      hostname = "git.hellish.dev";
      user = "git";
      identityFile = "/run/secrets/git/burner/ssh";
      identitiesOnly = true;
    };
    snehal = {
      hostname = "git.hellish.dev";
      user = "git";
      identityFile = "/run/secrets/git/snehal/ssh";
      identitiesOnly = true;
    };
  };
}
