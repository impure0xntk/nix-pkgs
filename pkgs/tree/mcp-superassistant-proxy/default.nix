{
  pkgs,
  lib,
  nix-update-script,
  ...
}:

pkgs.buildNpmPackage rec {
  pname = "mcp-superassistant-proxy";
  version = "0.1.9";

  src = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@srbhptl39/mcp-superassistant-proxy/-/mcp-superassistant-proxy-${version}.tgz";
    hash = "sha256-ucrfgb4+06caA8s1wW9wD36eDyQGUBNljhMWvZv+2K8=";
  };

  sourceRoot = "package";

  # Upstream publishes only tarball, no git source for proxy
  npmDeps = pkgs.importNpmLock {
    package = lib.importJSON ./package.json;
    packageLock = lib.importJSON ./package-lock.json;
  };
  npmConfigHook = pkgs.importNpmLock.npmConfigHook;

  dontNpmBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/node_modules/@srbhptl39/mcp-superassistant-proxy
    cp -r dist mcpconfig-example.json package.json $out/lib/node_modules/@srbhptl39/mcp-superassistant-proxy/
    cp -r node_modules $out/lib/node_modules/@srbhptl39/mcp-superassistant-proxy/
    chmod +x $out/lib/node_modules/@srbhptl39/mcp-superassistant-proxy/dist/index.js
    mkdir -p $out/bin
    ln -s $out/lib/node_modules/@srbhptl39/mcp-superassistant-proxy/dist/index.js $out/bin/mcp-superassistant-proxy
    runHook postInstall
  '';

  dontCheckForBrokenSymlinks = true;
  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Run MCP stdio servers to Chrome/Firefox extension over SSE or HTTP";
    homepage = "https://github.com/srbhptl39/MCP-SuperAssistant";
    license = lib.licenses.mit;
    mainProgram = "mcp-superassistant-proxy";
  };
}
