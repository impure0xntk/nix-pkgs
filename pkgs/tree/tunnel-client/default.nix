{
  lib,
  buildGoModule,
  fetchFromGitHub,
  ...
}:

buildGoModule rec {
  pname = "tunnel-client";
  version = "0.0.22";

  src = fetchFromGitHub {
    owner = "openai";
    repo = "tunnel-client";
    rev = "v${version}";
    hash = "sha256-UzTi1i7P8fwgEzHmQCPt4es1Hnl4WbN/CK4oD0JTGZI=";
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

  meta = {
    description = "Customer-run client for OpenAI Secure MCP Tunnel";
    homepage = "https://github.com/openai/tunnel-client";
    license = lib.licenses.asl20;
    mainProgram = "tunnel-client";
  };
}
