{
  pkgs,
  lib,
  nix-update-script,
  ...
}:
let
  rustPlatform = pkgs.unstable.rustPlatform;
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "multistack";
  version = "1.2.1";
  src = pkgs.fetchFromGitHub {
    owner = "gi-dellav";
    repo = "multistack";
    tag = "v${finalAttrs.version}";
    hash = "sha256-RT6mXRX+DpoRtcLx8mVAULXWLjkU8Aoy2WQQqhNR8XE=";
  };
  cargoHash = "sha256-s+4U6TvC+LdqZNwe7FYvU+u+M/0iBDNrvgt6fa1Z/3M=";
  passthru.updateScript = nix-update-script { };
  meta = {
    description = "Open source lightweight TUI for parallel agent management";
    homepage = "https://github.com/gi-dellav/multistack";
    license = lib.licenses.gpl3_0_only;
    mainProgram = "multistack";
  };
})
