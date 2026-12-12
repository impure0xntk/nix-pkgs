# agentgateway, MCP-focused gateway from agentgateway/agentgateway.
# Upstream publishes prebuilt static binaries (musl) per release, so
# derivation only unpacks and installs the matching binary instead
# of building the large Rust workspace from source.
#
# Update: bump `version` and both `hash` values. Hashes are the
# release `.sha256` files converted to SRI.

{
  lib,
  stdenvNoCC,
  fetchurl,
  ...
}:

let
  version = "1.8.1";
  baseUrl = "https://github.com/agentgateway/agentgateway/releases/download/v${version}";
  urls = {
    x86_64-linux = {
      url = "${baseUrl}/agentgateway-linux-amd64";
      hash = "sha256-ae0RnXlLdy6uq4TnOEBDqFV8OzNsehmIKErWglSbsZE=";
    };
    aarch64-linux = {
      url = "${baseUrl}/agentgateway-linux-arm64";
      hash = "sha256-yAZVhZZHRARoZ5+TZEUDhgrCMgFuvaVzZNtXz8IsSl4=";
    };
  };
  system = stdenvNoCC.hostPlatform.system;
in
stdenvNoCC.mkDerivation {
  pname = "agentgateway";
  inherit version;

  src = fetchurl (urls.${system} or (throw "agentgateway: unsupported system ${system}"));

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/agentgateway
    runHook postInstall
  '';

  meta = {
    description = "Open source agent gateway (MCP aggregation used here, LLM/A2A omitted)";
    homepage = "https://github.com/agentgateway/agentgateway";
    license = lib.licenses.asl20;
    mainProgram = "agentgateway";
    platforms = lib.platforms.linux;
  };
}
