{
  pkgs,
  lib,
  nix-update-script,
  ...
}:
pkgs.rustPlatform.buildRustPackage (finalAttrs: {
  pname = "bitwarden-agent-access";
  version = "0.11.0";

  src = pkgs.fetchFromGitHub {
    owner = "bitwarden";
    repo = "agent-access";
    rev = "v${finalAttrs.version}";
    hash = "sha256-rBt7KwzzkDruOUECvDk845eH9rHjXg+6MOwC8U1cozA=";
  };

  # All dependencies come from crates.io with checksums in the lockfile, so
  # importCargoLock can fetch each crate as a fixed-output derivation.
  cargoLock.lockFile = "${finalAttrs.src}/Cargo.lock";

  # The workspace also contains the SDK crates and ap-proxy (relay); the CLI
  # binary `aac` is the ap-cli crate. Build only that package.
  cargoBuildFlags = [
    "-p"
    "ap-cli"
  ];

  # tokio-tungstenite's native-websocket feature pulls in native-tls, whose
  # openssl-sys build script needs pkg-config and a nixpkgs OpenSSL to link
  # against in the sandbox.
  nativeBuildInputs = with pkgs; [
    pkg-config
  ];

  buildInputs = with pkgs; [
    openssl
  ];

  # Standard nix-update: upstream tags releases as vX.Y.Z, and cargoLock
  # reads the lockfile from src, so only version and src hash need bumping.
  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Agent Access CLI (aac): scoped credential delivery to AI agents over an end-to-end encrypted tunnel";
    homepage = "https://github.com/bitwarden/agent-access";
    license = lib.licenses.asl20;
    mainProgram = "aac";
    platforms = lib.platforms.linux;
  };
})
