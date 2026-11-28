{
  pkgs,
  lib,
  ...
}: let
  # To pin mcp
  pythonRev = pkgs.multiverse.revOf "python3" "3.14.7";
  pythonPkgs = (pkgs.multiverse.at pythonRev).python3Packages;

  version = "6.4.0";
  src = pkgs.fetchFromGitHub {
    owner = "dgunning";
    repo = "edgartools";
    rev = "v${version}";
    hash = "sha256-6LTmMJgaKgmLz678Lv2Rs/RLe/49wjb0xE55p3Fsn2I=";
  };

  # Not in nixpkgs.
  httpxthrottlecache = pythonPkgs.callPackage ./httpxthrottlecache.nix {};
in
  pythonPkgs.buildPythonApplication {
    pname = "mcp-server-edgartools";
    inherit version src;

    pyproject = true;

    nativeBuildInputs = with pythonPkgs; [
      pythonRelaxDepsHook
    ];

    build-system = with pythonPkgs; [
      hatchling
    ];

    dependencies = with pythonPkgs; [
      anyascii
      httpx2
      httpxthrottlecache
      humanize
      jinja2
      lxml
      orjson
      pandas
      pyarrow
      pydantic
      pyrate-limiter
      rank-bm25
      rapidfuzz
      rich
      stamina
      tabulate
      tqdm
      truststore

      # [ai] extra, needed by the MCP entrypoint.
      mcp
      starlette
      tiktoken
      uvicorn
    ];

    # The pinned multiverse rev cannot satisfy the upstream floors, relax and use
    # what is pinned.
    pythonRelaxDeps = [
      "httpx2"
      "lxml"
      "httpxthrottlecache"
    ];

    doCheck = false;

    pythonImportsCheck = [
      "edgar"
      "edgar.ai.mcp.server"
    ];

    meta = {
      description = "MCP server exposing SEC EDGAR filings, financial statements and ownership data";
      homepage = "https://github.com/dgunning/edgartools";
      license = lib.licenses.mit;
      mainProgram = "edgartools-mcp";
    };
  }
