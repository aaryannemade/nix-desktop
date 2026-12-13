# AGENTS.md

NixOS flake (nixpkgs `nixos-26.11` + home-manager) for multiple hosts. User `aaryan`, all x86_64-linux.

## Commands
- Apply: `sudo nixos-rebuild switch --flake .#<host>`, or the shell alias `nrs` on each host (runs `nh os switch ~/nix-desktop#<host>`).
- Cheap check without building: `nix eval .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath`.
- Format: `nix fmt` (runs `nixfmt` over every `*.nix`).
- No tests and no CI on push. The only workflow (`.github/workflows/build-images.yml`) is a manual image release.
- Flakes ignore untracked files: `git add` new files before you eval or build.

## Layout and wiring
- `hosts/default.nix`: `mkHost` defines hosts: `phantom` and `wraith` (`platform = "nixos"`), `specter` and `banshee` (`"wsl"`). `installer` and `installer-wsl` are standalone image configs that do not use `mkHost`.
- Special args passed to both NixOS and HM modules: `inputs`, `hostname`, `username`, `platform`, `unstablePkgs` (nixos-unstable, unfree allowed), `homeDirectory`, `import-tree`. HM modules also get `shownGpus`.
- System side: `hosts/<host>/configuration.nix` → `../../configuration.nix` → `system/` (`shared/` plus the platform dir) and `services/` (dispatched by platform).
- Home side: `home.nix` auto-imports `modules/` with `import-tree`. import-tree **skips `_`-prefixed paths**, so `_foo.nix` files load only when a category file (e.g. `modules/ai/ai.nix`) lists them, usually inside `lib.optionals (platform == ...)`. A new non-underscore file under `modules/` loads automatically on every host.
- Per-host hardware tweaks (CUDA etc.) live in `hosts/overrides/*.nix`. Each host opts in through its own `overrides.nix`, using `lib.mkForce` on top of `lib.mkDefault` values set in `system/shared`.
- HM modules can read system config via `osConfig`, e.g. `osConfig.age.secrets.<name>.path`.

## Conventions
- Unfree packages: do **not** set `allowUnfree` or `allowUnfreePredicate`. Add the package name to `my.unfreePackages = [ "<lib.getName pkg>" ];` next to the package. This works in both NixOS and HM modules (see `system/shared/unfree.nix`).
- Platform branching uses the `platform` arg (`nixos`/`wsl`/`darwin`). Darwin is scaffolded but no darwin host exists yet.
- Binary caches are set in `flake.nix` `nixConfig`. `nix-cachyos-kernel` deliberately does not follow our nixpkgs, so it keeps hitting its own cache.

## Secrets (agenix)
- Recipients are listed in `secrets/secrets.nix`. Declarations go in `system/shared/secrets.nix`. Only commit `*.age` files, never plaintext.
- Edit a secret: `nix run github:ryantm/agenix -- -e <name>.age -i /etc/ssh/ssh_host_ed25519_key` (run from `secrets/`). Rekey after changing recipients: `... -- -r -i /etc/ssh/ssh_host_ed25519_key`.
- A failed decryption creates an **empty placeholder file** and does not fail activation. A missing key may only surface later, when something consumes it.

## Images
- `nix run .#installer-iso` and `nix run .#installer-wsl -- out.wsl` refuse to run with uncommitted tracked changes. They embed a git bundle of the repo, which is why they need `--impure` and `NIX_DESKTOP_GIT_BUNDLE`.

## Agent skills
- Skill sources and selection live in the external `skills-hub` input (github:aaryannemade/agent-skills), not in this repo. Change them there, then run `nix flake update skills-hub` and rebuild.
