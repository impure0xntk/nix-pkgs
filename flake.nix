{
  inputs = {
    nixpkgs.url = "github:Nixos/nixpkgs/release-26.11";
    nixpkgs-unstable.url = "github:Nixos/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";

    pyproject-nix = {
      url = "github:nix-community/pyproject.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    uv2nix = {
      url = "github:adisbladis/uv2nix";
      inputs = {
        pyproject-nix.follows = "pyproject-nix";
        nixpkgs.follows = "nixpkgs";
      };
    };
    pyproject-build-systems = {
      url = "github:pyproject-nix/build-system-pkgs";
      inputs = {
        pyproject-nix.follows = "pyproject-nix";
        uv2nix.follows = "uv2nix";
        nixpkgs.follows = "nixpkgs";
      };
    };

    bun2nix = {
      url = "github:nix-community/bun2nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    nix-multiverse = {
      url = "github:fzakaria/nixpkgs-multiverse";
    };

    zed-extensions = {
      # For buildZed...Packages only
      url = "github:SwornSystems/nix-zed-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-lib = {
      url = "github:impure0xntk/nix-lib";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
      };
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      flake-utils,
      nix-lib,
      ...
    }@inputs:
    let
      pkgsPath = ./pkgs;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      mkSystemOutputs =
        system:
        let
          lib = nix-lib.lib.${system};

          myOverlays = import ./overlays {
            inherit
              inputs
              system
              pkgsPath
              lib
              ;
          };

          myPkgs = import nixpkgs {
            inherit system;
            config = {
              allowUnfree = true;
              # fastmcp-slim is broken upstream in this nixpkgs, but fastmcp
              # (and its dependents) still evaluate; warn instead of refusing
              # so the auto-scanned checks cover every tree package.
              problems.handlers.fastmcp-slim.broken = "warn";
              # zulu8 (required by umlgraph/byteman) transitively evaluates
              # gtk2, which is broken in 26.11; warn instead of refusing.
              problems.handlers."gtk+".broken = "warn";
            };
            overlays = [ myOverlays ];
          };
        in
        {
          overlays = myOverlays;
          # Output that nix-update --flake resolves. my.* via the overlay is
          # unreachable from packages/legacyPackages, so expose the same
          # package set as packages. Keep only derivations: non-derivation
          # helpers (pkgs.multiverse) stay on the overlay top level, and
          # unusable tree entries are dropped so flake check can walk every
          # packages attribute. Keep the raw derivations so that
          # version/hash source positions still point into default.nix
          # (a symlinkJoin wrapper would break in-place rewriting).
          packages = nixpkgs.lib.filterAttrs (
            _name: pkg:
              # attrs set is evaluated lazily; forcing the derivation check
              # would evaluate every value, including tree entries that
              # cannot be called (default.nix.bak only). Guard with a thunk
              # probe so one bad entry does not poison the whole set.
              let
                probe = builtins.tryEval (nixpkgs.lib.isDerivation pkg);
              in
              probe.success && probe.value
          ) myPkgs.my;
          checks = import ./tests {
            inherit lib;
            pkgs = myPkgs;
          };
        };

      systemOutputs = nixpkgs.lib.genAttrs systems mkSystemOutputs;
    in
    {
      overlays = nixpkgs.lib.genAttrs systems (system: systemOutputs.${system}.overlays);

      packages = nixpkgs.lib.genAttrs systems (system: systemOutputs.${system}.packages);

      checks = nixpkgs.lib.genAttrs systems (system: systemOutputs.${system}.checks);
    };
}
