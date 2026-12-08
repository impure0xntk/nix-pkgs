# TODO: not working...WIP
{ pkgs,
  ... }:
with pkgs.python3Packages;
let
  pygraphviz = pkgs.python3Packages.buildPythonApplication rec {
    pname = "pygraphviz";
    version = "1.12";
    pyproject = true;

    src = fetchPypi {
      inherit pname version;
      hash  = "sha256-iwuSB5VAEvO2cOU7j49EiijRK9u89pJJMTvY2+aAFS8=";
    };
    # graphviz 15 changed gvRenderData length to size_t*; the bundled
    # SWIG wrapper still declares unsigned int*. Patch the declaration
    # and the generated wrapper to match the installed header.
    patches = [
      (pkgs.writeText "pygraphviz-size_t.patch" ''
        diff --git a/pygraphviz/graphviz.i b/pygraphviz/graphviz.i
        --- a/pygraphviz/graphviz.i
        +++ b/pygraphviz/graphviz.i
        @@ -335,6 +335,6 @@
         %include <cstring.i>
         %include <typemaps.i>
        -%cstring_output_allocate_size(char **result, unsigned int* size, free(*$1));
        -int gvRenderData(GVC_t *gvc, Agraph_t* g, char *format, char **result, unsigned int *size);
        +%cstring_output_allocate_size(char **result, size_t* size, free(*$1));
        +int gvRenderData(GVC_t *gvc, Agraph_t* g, char *format, char **result, size_t *size);
         /* Free memory allocated and pointed to by *result in gvRenderData */
         diff --git a/pygraphviz/graphviz_wrap.c b/pygraphviz/graphviz_wrap.c
        --- a/pygraphviz/graphviz_wrap.c
        +++ b/pygraphviz/graphviz_wrap.c
        @@ -5393,7 +5393,7 @@
           Agraph_t *arg2 = (Agraph_t *) 0 ;
           char *arg3 = (char *) 0 ;
           char **arg4 = (char **) 0 ;
        -  unsigned int *arg5 = (unsigned int *) 0 ;
        +  size_t *arg5 = (size_t *) 0 ;
           void *argp1 = 0 ;
           int res1 = 0 ;
           void *argp2 = 0 ;
        @@ -5401,7 +5401,7 @@
           int res3 ;
           char *buf3 = 0 ;
           int alloc3 = 0 ;
           char *temp4 = 0 ;
        -  unsigned int tempn4 ;
        +  size_t tempn4 ;
           PyObject *swig_obj[3] ;
           int result;
      '')
    ];
    nativeBuildInputs = [ setuptools pkgs.graphviz-nox ];
    preConfigure = ''
      export LDFLAGS="-L${pkgs.graphviz-nox}/lib"
      export CFLAGS="-I${pkgs.graphviz-nox}/include"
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
  version = "0.2.0";
  pyproject = true;
  build-system = [ setuptools ];
  src = pkgs.fetchPypi { # small
    inherit pname version;
    hash = "sha256-p0M09RzPctGXzEv+0mIQaKR/YLA/7lh2/8fa/gz76UY=";
  };
  nativeBuildInputs = [ pip pytest ];
  propagatedBuildInputs = [
    pkgs.graphviz-nox
    pkgs.fontconfig
    svg-path
    raven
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
