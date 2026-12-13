# NixOS Desktop Configuration

NixOS flake (nixpkgs `nixos-26.11` + Home Manager) for my desktops and WSL
machines. One user (`aaryan`), all `x86_64-linux`.

## Hosts

| Host | Platform | Notes |
| --- | --- | --- |
| `phantom` | NixOS | ASUS laptop (asusd, power-profiles, CUDA overrides) |
| `wraith` | NixOS | Desktop (wired, wake-on-LAN, extra drive mounts) |
| `specter` | WSL | NixOS-WSL |
| `banshee` | WSL | NixOS-WSL |

Hosts are defined with `mkHost` in `hosts/default.nix`. `installer` and
`installer-wsl` are standalone image configs and do not use `mkHost`.

## Quick start

```sh
git clone https://git.hellish.dev/adg/nix-desktop ~/nix-desktop
cd ~/nix-desktop

# Cheap check: evaluates the host without building it
nix eval .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath

# Apply
sudo nixos-rebuild switch --flake .#<host>
```

On an installed host the `nrs` shell alias does the same thing through `nh`
(`nh os switch ~/nix-desktop#<host>`).

Flakes ignore untracked files, so `git add` new files before evaluating or
building.

## Layout

| Path | Purpose |
| --- | --- |
| `flake.nix` | Inputs, binary caches (`nixConfig`), outputs |
| `hosts/` | `mkHost` and per-host config; CUDA/GPU tweaks in `hosts/overrides/` |
| `configuration.nix` | Common system config, pulls in `system/` and `services/` |
| `system/` | System modules: `shared/` plus `nixos/`, `wsl/` or `darwin/` |
| `services/` | System services, dispatched by platform |
| `home.nix` | Home Manager entry point, auto-imports `modules/` |
| `modules/` | Home Manager modules grouped by category (ai, browsers, development, gaming, shell, ...) |
| `secrets/` | agenix-encrypted `*.age` files and the recipient list |
| `images/` | Installer ISO and WSL image builds |

### Adding a Home Manager module

`home.nix` loads everything under `modules/` with `import-tree`, which skips
paths starting with `_`. A new non-underscore file loads on every host. Put
the implementation in a `_name.nix` file and list it from the category file
(for example `modules/ai/ai.nix`), usually inside a `platform` check, so you
control where it loads.

### Development environments (devenv)

`modules/development/_devenv.nix` installs [devenv](https://devenv.sh) plus
direnv with nix-direnv on every host. The devenv binary cache is listed in the
`nixConfig` of `flake.nix` with the other substituters. In a project:

```sh
devenv init        # creates devenv.nix, devenv.yaml and .envrc
direnv allow       # activates the environment whenever you cd into the project
devenv shell       # or enter it manually
```

### Unfree packages

Do not set `allowUnfree`. Add the package name next to the package instead:

```nix
my.unfreePackages = [ "<lib.getName pkg>" ];
```

## Secrets

Secrets use [agenix](https://github.com/ryantm/agenix). Recipients are listed
in `secrets/secrets.nix` and declarations live in `system/shared/secrets.nix`.
Only commit `*.age` files.

```sh
cd secrets
# Edit a secret
nix run github:ryantm/agenix -- -e <name>.age -i /etc/ssh/ssh_host_ed25519_key
# Rekey after changing recipients
nix run github:ryantm/agenix -- -r -i /etc/ssh/ssh_host_ed25519_key
```

A failed decryption leaves an empty placeholder file and does not fail
activation, so a missing key may only show up later.

## Formatting

```sh
nix fmt
```

## Images

```sh
nix run .#installer-iso
nix run .#installer-wsl -- out.wsl
```

Both refuse to run with uncommitted tracked changes because they embed a git
bundle of the repo (they need `--impure` and `NIX_DESKTOP_GIT_BUNDLE`).

## Agent skills

[skills-hub](https://git.hellish.dev/adg/agent-skills) owns the pinned skill
sources and selection through agent-skills-nix. `modules/ai/_skills.nix`
imports its Home Manager module and installs the selected skills on all
regular hosts:

- Shared skills: `$XDG_CONFIG_HOME/agents/skills` (normally
  `~/.config/agents/skills`). OpenCode explicitly loads this directory through
  `skills.paths`; it is not an automatic discovery location.

Change sources or selection in the hub repository, then update this consumer
and apply it:

```sh
nix flake update skills-hub
sudo nixos-rebuild switch --flake .#<hostname>
```

Quit and restart OpenCode after activation to load the updated skills.

## Tasks

Planned work is tracked at [tasks.hellish.dev](https://tasks.hellish.dev) and
synced with this repository's issues.
