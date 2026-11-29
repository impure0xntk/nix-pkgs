# Azul Zulu 25 LTS with JavaFX. Since nixpkgs 26.11 the dist comes from
# sources/25.json, so select the FX variant with enableJavaFX.
{pkgs, ...}:
(pkgs.zulu25.override {
  enableJavaFX = true;
}).overrideAttrs (prev: {
  # failed to launch some gtk tools workaround.
  nativeBuildInputs = prev.nativeBuildInputs ++ [
    pkgs.wrapGAppsHook3
  ];
})
