# TODO: not working...WIP
{ pkgs,
  ... }:
with pkgs.python3Packages;
let
  pygraphviz = pkgs.python3Packages.buildPythonApplication rec {
    pname = "pygraphviz";
    version = "2.0.4";
    pyproject = true;
    build-system = [ setuptools ];
    postPatch = ''
      substituteInPlace pyproject.toml \
        --replace-fail ', "swig>4.1.0"' ""
    '';

    src = fetchPypi {
      inherit pname version;
      hash  = "sha256-UQFk25q8W3/9eQB+2UY4lYwBkMggaFOwfdoF+hBQuCk=";
    };

    nativeBuildInputs = [ setuptools pkgs.swig pkgs.graphviz ];
    buildInputs = [ pkgs.graphviz ];
    env.GRAPHVIZ_PREFIX = "${pkgs.graphviz}";
    preConfigure = ''
      export LDFLAGS="-L${pkgs.graphviz}/lib -L${pkgs.graphviz}/lib/graphviz"
      export CFLAGS="-I${pkgs.graphviz}/include"
    '';

    meta = with pkgs.lib; {
      homepage = "https://github.com/pygraphviz/pygraphviz/";
      description = "Python interface to Graphviz graph drawing package";
      license = with licenses; [bsd3];
      platforms = platforms.linux;
    };
  };
in
pkgs.python3Packages.buildPythonPackage rec {
  pname = "graphviz2drawio";
  version = "1.2.0";
  pyproject = true;
  build-system = [ pkgs.python3Packages.uv-build ];
  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail 'uv_build>=0.11,<0.12' 'uv_build>=0.11' \
      --replace-fail '"svg.path<7.0"' '"svg.path>=6.3"'
  '';
  src = pkgs.fetchPypi { # small
    inherit pname version;
    hash = "sha256-daR3Xdl1yTL/fiv6Scxexsjx3/53o7W1bUCuOFCvaSs=";
  };
  nativeBuildInputs = [ pip pytest ];
  propagatedBuildInputs = [
    pkgs.graphviz
    pkgs.fontconfig
    svg-path
    pkgs.python3Packages.puremagic
    pygraphviz
  ];
  makeWrapperArgs = [
    "--set" "FONTCONFIG_FILE" "${pkgs.fontconfig.out}/etc/fonts/fonts.conf"
  ];
  dontUseSetuptoolsCheck = true;

  meta = with pkgs.lib; {
    homepage = "https://github.com/hbmartin/graphviz2drawio";
    description = "Convert graphviz (dot) files into draw.io (mxGraph) format";
    license = with licenses; [gpl3];
    platforms = platforms.linux;
  };
}
