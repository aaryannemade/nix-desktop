{ ... }:

{
  programs.lazygit = {
    enable = true;
    settings = {
      services = {
        "hell" = "gitea:git.hellish.dev";
        "hell-fire" = "gitea:git.hellish.dev";
        "gh" = "github:github.com";
        "gh-burner" = "github:github.com";
        "glab" = "gitlab:gitlab.com";
        "glab-burner" = "gitlab:gitlab.com";
      };
    };
  };
}
