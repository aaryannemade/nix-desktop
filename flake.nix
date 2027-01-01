{
  description = "NixOS for Desktop";

  nixConfig = {
    extra-substituters = [
      "https://noctalia.cachix.org"
      "https://cache.nixos-cuda.org"
      "https://cache.lantian.pub/lantian"
      "https://devenv.cachix.org"
    ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
      "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
    ];
  };

  inputs = {
    import-tree = {
      url = "github:denful/import-tree";
    };

    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixos-26.11";
    };

    nixpkgs-unstable = {
      url = "github:NixOS/nixpkgs/nixos-unstable";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    blender = {
      url = "git+https://git.hellish.dev/nix-flakes/blender?ref=latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mangowm = {
      url = "github:mangowm/mango";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia = {
      url = "github:noctalia-dev/noctalia";
    };

    # CachyOS kernels (system/nixos/kernel.nix). The `release` branch only
    # advances after upstream's Hydra has built (and cached) the kernels, NVIDIA
    # test configs included. Deliberately NOT following our nixpkgs: its
    # `pinned` overlay builds against its own nixos-unstable-small pin, which
    # is what the binary cache contains. That pin also supplies the NVIDIA
    # driver, so `nix flake update nix-cachyos-kernel` bumps kernel + driver.
    nix-cachyos-kernel = {
      url = "github:xddxdd/nix-cachyos-kernel/release";
    };

    opendeck-nix = {
      url = "github:Yeradon/opendeck-nix";
    };

    opencode = {
      url = "git+https://git.hellish.dev/nix-flakes/opencode-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    kaneo-nix = {
      url = "git+https://git.hellish.dev/nix-flakes/kaneo-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    opencode-basic-memory = {
      url = "git+https://git.hellish.dev/adg/opencode-basic-memory?ref=release";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    helium = {
      url = "git+https://git.hellish.dev/nix-flakes/helium?ref=latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    herdr = {
      url = "github:herdrdev/herdr";
    };

    ohmyzsh = {
      url = "github:ohmyzsh/ohmyzsh";
      flake = false;
    };

    skills-hub = {
      url = "git+https://git.hellish.dev/adg/agent-skills";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nvf = {
      url = "github:NotAShelf/nvf";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vpn-browser = {
      url = "git+https://git.hellish.dev/nix-flakes/vpn-browser?ref=latest";
    };

    librewolf = {
      url = "git+https://git.hellish.dev/nix-flakes/librewolf?ref=latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    bambu-studio = {
      url = "git+https://git.hellish.dev/nix-flakes/bambu-studio?ref=latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      mangowm,
      import-tree,
      ...
    }:
    let
      imageOutputs = import ./images {
        inherit self nixpkgs;
      };
    in
    {
      nixosConfigurations = import ./hosts {
        inherit
          nixpkgs
          home-manager
          mangowm
          import-tree
          inputs
          self
          ;
        repoBundle = imageOutputs.repoBundle;
      };

      packages.x86_64-linux = imageOutputs.packages;
      apps.x86_64-linux = imageOutputs.apps;

      formatter.x86_64-linux =
        let
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
        in
        pkgs.writeShellApplication {
          name = "nixfmt-tree";
          runtimeInputs = [
            pkgs.nixfmt
            pkgs.findutils
          ];
          text = ''
            if [ "$#" -eq 0 ]; then
              set -- .
            fi
            find "$@" -type f -name '*.nix' -print0 | xargs -0 -r nixfmt
          '';
        };
    };
}
