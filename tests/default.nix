{ pkgs, lib }:

let
  # Every package under pkgs/tree with a default.nix becomes a flake check,
  # so adding a directory there is enough to get it evaluated and built.
  names = map baseNameOf (lib.my.listDefaultNixDirs { path = ../pkgs/tree; });

  isCheckable =
    name:
    let
      pkg = pkgs.my.${name};
      meta = pkg.meta or { };
    in
    lib.isDerivation pkg
    && lib.meta.availableOn pkgs.stdenv.hostPlatform.system meta
    && !(meta.broken or false);
in
lib.listToAttrs (
  map (name: {
    inherit name;
    value = pkgs.my.${name};
  }) (lib.filter isCheckable names)
)
