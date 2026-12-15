{
  pkgs,
  lib,
  fetchFromGitHub,
  nix-update-script,
  ...
}:

pkgs.unstable.buildGoModule (finalAttrs: {
  pname = "ghqr";
  version = ".0.7.1";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "microsoft";
    repo = "ghqr";
    tag = "v${finalAttrs.version}";
    hash = "sha256-WFSR9jsCTyNyJLfVeCKHsRgPByXAS7RXJwGCITd200s=";
  };

  vendorHash = "sha256-4iqK5lfk0xTXH3qLatbW/ncrAPdRoqZJimHdTNGPI80=";

  ldflags = [ "-s" ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "GitHub Quick Review: Evaluate your enterprise and organizations against GitHub best practices";
    homepage = "https://github.com/microsoft/ghqr";
    changelog = "https://github.com/microsoft/ghqr/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ ];
    mainProgram = "ghqr";
  };
})
