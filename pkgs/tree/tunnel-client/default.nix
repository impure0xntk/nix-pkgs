{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
  ...
}:

buildGoModule rec {
  pname = "tunnel-client";
  version = "0.0.23";

  src = fetchFromGitHub {
    owner = "openai";
    repo = "tunnel-client";
    rev = "v${version}";
    hash = "sha256-TApZt1K3jn0NGGT/bgE3WkNtJZUxBvfj6V4jncyVj+c=";
  };

  vendorHash = "sha256-XhGvIzFIJY9RLnUcK52IETfSfr9N4nFZ31G7NGGyGwk=";

  subPackages = [ "cmd/client" ];

  ldflags = [
    "-s"
    "-w"
  ];

  postInstall = ''
    mv $out/bin/client $out/bin/tunnel-client
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Customer-run client for OpenAI Secure MCP Tunnel";
    homepage = "https://github.com/openai/tunnel-client";
    license = lib.licenses.asl20;
    mainProgram = "tunnel-client";
  };
}
