{ pkgs,
  jdk,
  nix-update-script,
  ... }:
let
in pkgs.stdenv.mkDerivation rec {
  pname = "UMLDoclet";
  version = "2.3.4";
  src = pkgs.fetchurl {
    url = "https://github.com/talsma-ict/umldoclet/releases/download/${version}/umldoclet-${version}.jar";
    hash = "sha256-Q+D2nFsMFASuYUun1JCDxVRFim/5n1dVjjlPu1DPjLs=";
  };
  buildInputs = [ jdk ];
  phases = ["installPhase"];
  installPhase = ''
    mkdir -p $out/share
    cp $src $out/share/umldoclet.jar
  '';

  passthru.updateScript = nix-update-script { };

  meta = with pkgs.lib; {
    homepage = "https://github.com/talsma-ict/umldoclet";
    description = "Doclet for the JavaDoc tool that generates UML diagrams from the code.";
    license = with licenses; [asl20];
    platforms = platforms.linux;
  };
}

