# https://nix.dev/tutorials/callpackage.html
# callPackage passes an attribute from the pkgs attribute set if it exists.
#
# Ref:
#   https://github.com/NixOS/nixpkgs/blob/master/pkgs/top-level/all-packages.nix
#
attrs@{pkgs, lib, ...}:
let
  args = import ./top-level attrs;

  genOverlayPackages = path: finalPkgs: args:
    let
      # listDirs returns every directory, including ones without a
      # default.nix (e.g. a lone default.nix.bak). Calling those makes
      # callPackage fail on the missing file as soon as any value is
      # forced, which then poisons attrNames walks. Keep only dirs that
      # actually have a default.nix, matching listDefaultNixDirs.
      packageList = lib.my.listDefaultNixDirs { inherit path; };
      packages = builtins.listToAttrs (
        map ( v: { name = baseNameOf v; value = (finalPkgs.callPackage v args); } )
        packageList);
    in packages;

  # Build tree packages with access to unstable and pythonOverlay
  treePkgs = genOverlayPackages ./tree pkgs args;
in
  treePkgs
