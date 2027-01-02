{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
  ...
}:

buildGoModule rec {
  pname = "wg-wss-bridge";
  version = "0.1.0";

  src = fetchFromGitHub {
    owner = "impure0xntk";
    repo = "wg-wss-bridge";
    rev = "v${version}";
    hash = "sha256-d3Oi3dKgSCS2YEbw2IY208O+hgj4JBPtlDZOoMiBhFE=";
  };

  # Standard library only, so there is nothing to vendor.
  vendorHash = null;

  ldflags = [
    "-s"
    "-w"
    "-X main.version=${version}"
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Framed TCP to UDP bridge for WireGuard-over-WSS (hub side)";
    homepage = "https://github.com/impure0xntk/wg-wss-bridge";
    license = lib.licenses.asl20;
    mainProgram = "wg-wss-bridge";
    platforms = lib.platforms.linux;
  };
}
