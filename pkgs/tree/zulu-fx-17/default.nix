# Since nixpkgs 26.11 the dist comes from sources/17.json, so select the FX
# variant with enableJavaFX.
{pkgs, ...}:
(pkgs.zulu17.override {
  enableJavaFX = true;
}).overrideAttrs (prev: {
  # failed to launch some gtk tools workaround.
  nativeBuildInputs = prev.nativeBuildInputs ++ [
    pkgs.wrapGAppsHook3
  ];
})
