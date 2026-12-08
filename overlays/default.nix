# Inspire: https://github.com/tiredofit/home/blob/main/overlays/default.nix
{
  inputs,
  system,
  lib,
  pkgsPath,
  ...
}:
let
  javaPackagesOverlay = import ./java-packages.nix;

  pythonOverlay = (
    import ./python-packages {
      uv2nix = inputs.uv2nix;
      pyproject-nix = inputs.pyproject-nix;
      pyproject-build-systems = inputs.pyproject-build-systems;
    }
  );

  # Compose the helper overlays as real overlays so their attributes land on
  # the fixpoint (`final`). A shallow `final // ...` merge would only exist
  # inside this overlay, leaving `final.callPackage` unable to supply them.
  composedOverlays = lib.composeManyExtensions [
    javaPackagesOverlay
    pythonOverlay
    inputs.bun2nix.overlays.default
    inputs.zed-extensions.overlays.default
  ];

  myOverlay =
    final: prev:
    let
      purePkgsOptions = {
        system = final.stdenv.hostPlatform.system;
        config.allowUnfree = true;
      };

      stable = import inputs.nixpkgs purePkgsOptions;
      unstable = import inputs.nixpkgs-unstable purePkgsOptions;

      # nixpkgs-multiverse: access every nixpkgs revision's packages via pkgs.multiverse
      multiverse = inputs.nix-multiverse.lib.mkMultiverse {
        inherit system;
        config.allowUnfree = true;
      };

      # `final` here already contains the composed helper attributes, since
      # composedOverlays wraps myOverlay in the flake output below.
      my = (import pkgsPath {
        inherit lib prev;
        pkgs = final;
        uvPkgs = final;
      }) // {
        multiverse = multiverse;
      };
    in
    {
      my = my;
      inherit stable unstable;
      multiverse = multiverse;
    };
in
# The helper overlays must run outside myOverlay so that `final` inside it
# is the fixpoint including them; wrapping with composeManyExtensions
# achieves that without a shallow merge.
lib.composeManyExtensions [ composedOverlays myOverlay ]
