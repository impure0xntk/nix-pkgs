{ pkgs, lib, nix-update-script, ... }:
pkgs.buildNpmPackage rec {
  pname = "supergateway";
  version = "4.4.0";
  src = pkgs.fetchFromGitHub {
    owner = "supercorp-ai";
    repo = "supergateway";
    rev = "v${version}";
    hash = "sha256-EEtP3crqw5YRAXYxcNMzeYWA2BJC2QKer9Jgxrxt0f0=";
  };
  npmDeps = pkgs.importNpmLock {
    package = lib.importJSON "${src}/package.json";
    packageLock = lib.importJSON "${src}/package-lock.json";
  };
  npmConfigHook = pkgs.importNpmLock.npmConfigHook;
  nativeBuildInputs = with pkgs; [
    typescript
  ];
  postPatch = ''
    # husky prepare runs git hooks setup; skip it offline.
    substituteInPlace package.json \
      --replace '"prepare": "husky",' '"prepare": "echo skipping husky prepare",'
  '';
  # prebuild wipes dist; run tsc directly.
  npmBuildScript = "build";
  preBuild = ''
    rm -rf dist
  '';
  dontCheckForBrokenSymlinks = true;
  passthru.updateScript = nix-update-script { };
  meta = {
    description = "Run MCP stdio servers over SSE, WS or Streamable HTTP";
    homepage = "https://github.com/supercorp-ai/supergateway";
    license = lib.licenses.mit;
    mainProgram = "supergateway";
  };
}
