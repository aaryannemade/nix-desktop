{
  pkgs,
  inputs,
  ...
}:

# herdr — terminal workspace manager / runtime for AI coding agents.
#
# Config lives at ~/.config/herdr/config.toml. We generate it from Nix so the
# whole thing is declarative.
#
# CAVEAT: because the file becomes a read-only symlink into the Nix store,
# herdr cannot write back to it. That means the in-app Settings UI, the
# first-run onboarding writeback, and `herdr config reset-keys` will fail to
# persist. Everything must be changed here instead. `onboarding = false` below
# skips the first-run flow so herdr never tries to write on startup.
#
# After editing: rebuild, then `herdr server reload-config` (or `reload config`
# from the global menu) to pick up changes without restarting panes.
# Full option list: https://herdr.dev/docs/config-reference/
let
  toml = pkgs.formats.toml { };

  herdrPkg = inputs.herdr.packages.${pkgs.stdenv.hostPlatform.system}.default;

  # `herdr integration install opencode` is an imperative command that drops
  # files into ~/.config/opencode/. That fights with a declarative setup, so we
  # run the installer inside a build sandbox and capture what it emits. The
  # payload is embedded in the herdr binary, so this pins the integration to
  # the exact herdr version from flake.lock automatically.
  #
  # The installer refuses to run unless the opencode config dir already exists,
  # hence the mkdir. It only writes local files -- no network access needed.
  #
  # It emits five files. We copy four; the fifth, cli.json, is OpenCode 2's
  # terminal-client config, which modules/ai/_opencode.nix owns. Its only
  # herdr content, the `./herdr-opencode` plugin entry, is contributed via
  # my.opencode.cliPlugins below instead. Dropping any of the other four
  # downgrades `herdr integration status` to "needs repair".
  herdrOpencodeIntegration = pkgs.runCommand "herdr-opencode-integration" { } ''
    export HOME="$NIX_BUILD_TOP/home"
    mkdir -p "$HOME/.config/opencode"
    ${herdrPkg}/bin/herdr integration install opencode

    mkdir -p "$out"
    cd "$HOME/.config/opencode"
    cp --parents \
      plugins/herdr-agent-state.js \
      herdr-tui-session.js \
      tui.jsonc \
      herdr-opencode/tui.js \
      "$out/"
  '';

  # xdg.configFile.<name>.source wants a bare store path; Nix's path coercion
  # rejects a "${drv}/subpath" string ("not the right placeholder for this
  # derivation output"). So slice each file out into its own single-file
  # derivation. The bundle above is built once and shared by all four.
  integrationFile =
    name: subpath:
    pkgs.runCommand "herdr-opencode-${name}" { } ''
      cp "${herdrOpencodeIntegration}/${subpath}" "$out"
    '';
in
{
  home.packages = [ herdrPkg ];

  # herdr's half of the opencode integration. Lives here rather than in
  # modules/ai/_opencode.nix because herdr owns these files; _opencode.nix owns
  # opencode.json and cli.json and manages neither plugins/ nor any of the
  # paths below, so there is no home-manager collision.
  #
  # These land as read-only store symlinks, so `herdr integration install` can
  # no longer overwrite them -- despite the "managed by herdr" header in the
  # generated files. That is intended: they now track the flake input instead.
  #
  # On OpenCode 2 the active piece is herdr-opencode/tui.js, registered as the
  # `./herdr-opencode` terminal plugin in cli.json (see my.opencode.cliPlugins
  # below); in a V2 full TUI it owns both session selection and lifecycle
  # reporting. plugins/herdr-agent-state.js, herdr-tui-session.js and
  # tui.jsonc are the V1 halves -- inert on V2, but still installed because
  # herdr reports "needs repair" without them.
  # NOTE: installing these files is necessary but NOT sufficient. herdr only
  # accepts state reports for a pane it has already claimed as an agent, and it
  # claims panes by matching the foreground process name. Nix's makeWrapper
  # renames opencode's real binary to `.opencode-unwrapped`, which herdr does
  # not recognise, so the pane stays a plain terminal and the Agents sidebar
  # stays empty no matter how healthy `herdr integration status` looks. The
  # workaround (HERDR_AGENT=opencode on the wrapper) lives in
  # modules/ai/_opencode.nix, next to the package it patches.
  xdg.configFile = {
    # Reports agent state (thinking/idle/waiting) to herdr over a unix socket;
    # this is what drives the sidebar status indicators configured below.
    # opencode auto-loads every file in ~/.config/opencode/plugins/ at startup.
    "opencode/plugins/herdr-agent-state.js".source =
      integrationFile "agent-state" "plugins/herdr-agent-state.js";

    "opencode/herdr-tui-session.js".source = integrationFile "tui-session" "herdr-tui-session.js";
    # Keep the real store path beside ../herdr-tui-session.js: the loader
    # resolves symlinks before resolving the entrypoint's relative import.
    "opencode/herdr-opencode".source = "${herdrOpencodeIntegration}/herdr-opencode";
    "opencode/tui.jsonc".source = integrationFile "tui-config" "tui.jsonc";
  };

  # OpenCode 2 TUI registration, exactly what `herdr integration install
  # opencode` writes to cli.json (resolved relative to ~/.config/opencode, so
  # it loads herdr-opencode/tui.js above). Re-check this entry when bumping
  # herdr if `herdr integration status` reports "needs repair".
  my.opencode.cliPlugins = [ "./herdr-opencode" ];

  xdg.configFile."herdr/config.toml".source = toml.generate "herdr-config.toml" {
    # Skip first-run setup; herdr would otherwise try to write this key back.
    onboarding = false;

    server = {
      # Virtual terminal size used for layout when no client is attached.
      headless_cols = 160;
      headless_rows = 50;
    };

    terminal = {
      # Unset default_shell => herdr uses $SHELL (zsh, see modules/shell/_zsh.nix).
      shell_mode = "auto";
      new_cwd = "follow";
      kitty_graphics = true;
    };

    session = {
      # Resume supported agent conversations after a server restart.
      resume_agents_on_restore = true;
    };

    worktrees = {
      directory = "~/.config/.herdr/worktrees";
    };

    remote = {
      manage_ssh_config = true;
    };

    theme = {
      name = "catppuccin";
      auto_switch = false;
    };

    ui = {
      tab_bar_position = "top";
      pane_borders = "auto";
      # Distinguish agent states by shape as well as colour.
      status_indicators = "symbols";
      window_title = "{hostname}: {workspace}";

      tab_bar_right = [
        { type = "zoom"; }
        { type = "hostname"; }
        {
          type = "datetime";
          format = "%H:%M";
        }
      ];
      tab_bar_right_separator = " · ";

      toast = {
        # "herdr" = in-app toast. Use "terminal" if you want notifications to
        # survive over SSH, or "system" for the local OS notification daemon.
        delivery = "herdr";
        delay_seconds = 1;
        herdr = {
          position = "bottom-right";
        };
      };

      sidebar = {
        agents = {
          row_gap = 0;
          rows = [
            [
              "state_icon"
              "machine"
              "workspace"
              "tab"
            ]
            [ "agent" ]
          ];
        };
        spaces = {
          row_gap = 0;
          rows = [
            [
              "state_icon"
              "workspace"
            ]
            [
              "branch"
              "git_status"
            ]
          ];
        };
      };
    };

    keys = {
      prefix = "ctrl+b";

      goto = [
        "prefix+g"
        "ctrl+alt+g"
      ];
      # Keep tmux-style bindings while adding Herdr's recommended direct
      # chords. ctrl+alt is largely unused by terminals and pane programs.
      new_tab = [
        "prefix+c"
        "ctrl+alt+c"
      ];
      next_tab = [
        "prefix+n"
        "ctrl+alt+l"
      ];
      previous_tab = [
        "prefix+p"
        "ctrl+alt+h"
      ];

      split_horizontal = [
        "prefix+minus"
        "ctrl+alt+shift+d"
      ];
      split_vertical = [
        "prefix+backslash"
        "ctrl+alt+d"
      ];
      zoom = [
        "prefix+z"
        "ctrl+alt+z"
      ];

      # Direct arrow-key focus alongside the vim-style prefix bindings.
      focus_pane_left = [
        "prefix+h"
        "ctrl+alt+left"
      ];
      focus_pane_down = [
        "prefix+j"
        "ctrl+alt+down"
      ];
      focus_pane_up = [
        "prefix+k"
        "ctrl+alt+up"
      ];
      focus_pane_right = [
        "prefix+l"
        "ctrl+alt+right"
      ];

      # navigate-mode movement (plain keys are allowed here only)
      navigate_pane_left = "h";
      navigate_pane_down = "j";
      navigate_pane_up = "k";
      navigate_pane_right = "l";

      # indexed jumps
      switch_tab = "prefix+1..9";
      switch_workspace = [
        "prefix+shift+1..9"
        "ctrl+alt+1..9"
      ];
      focus_agent = "prefix+alt+1..9";

      # Custom command keybindings -> [[keys.command]]
      command = [
        {
          key = "prefix+t";
          type = "popup";
          command = "exec \"\${SHELL:-sh}\"";
          description = "scratch terminal";
          width = "80%";
          height = "80%";
        }
        {
          key = "prefix+alt+g";
          type = "popup";
          command = "${pkgs.lazygit}/bin/lazygit";
          description = "lazygit";
          width = "90%";
          height = "90%";
        }
      ];
    };
  };
}
