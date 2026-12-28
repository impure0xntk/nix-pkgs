# Add -go suffix to avoid conflict with mcp-servers-nix's one
{
  pkgs,
  lib,
  nix-update-script,
  ...
}:
let
  package = pkgs.unstable.buildGo127Module (self: rec {
    pname = "mcp-server-devtools";
    version = "0.59.141";

    src = pkgs.fetchFromGitHub {
      owner = "sammcj";
      repo = "mcp-devtools";
      tag = "v${version}";
      hash = "sha256-qF3m2hMUiPCtCgKmp6DigkUmonN0HgrwzDvWjGW8jgQ=";
    };
    vendorHash = "sha256-Pe8kU41JvkjrX8xuKwhVxXnP2B04hYiPF9QbFgO5Lt4=";

    postPatch = ''
      substituteInPlace go.mod --replace "go 1.27.5" "go 1.27.4"
    '';

    # tests/benchmarks build failure workaround
    preBuild = ''
      rm -rf tests
    '';

    doCheck = false; # some deps try to connect internet

    passthru.updateScript = nix-update-script { };

    meta = {
      description = "A modular MCP server that provides commonly used developer tools for AI coding agents";
      homepage = "https://github.com/sammcj/mcp-devtools";
      license = lib.licenses.asl20;
      mainProgram = "mcp-devtools";
    };
  });
in package.overrideAttrs (old: {
  passthru = old.passthru // {
    withPackages = ps:
      pkgs.runCommand package.meta.mainProgram { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
        makeWrapper ${package}/bin/${package.meta.mainProgram} $out/bin/${package.meta.mainProgram} \
          --set PATH ${lib.makeBinPath ps}
    '';
  };
})
