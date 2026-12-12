{
  pkgs,
  lib,
  ...
}:
let
  # To pin mcp (1.x): server.py uses mcp.server.fastmcp, which current
  # nixpkgs ships as 2.x, so use the same pinned rev as arxiv/yfinance.
  pythonRev = pkgs.multiverse.revOf "python3" "3.14.7";
  pythonPkgs = (pkgs.multiverse.at pythonRev).python3Packages;

  version = "0.1.0";
  src = pkgs.fetchFromGitHub {
    owner = "Hsky16";
    repo = "yahoo_realtime_search";
    rev = "4c4fe8c743d5bc7b49b3f11be433a1cf90e539dc";
    hash = "sha256-GsOBXl7wkSIla7a2bsJtHvG1ZzTAJk91aGPA2ZoSGT0=";
  };
in
pythonPkgs.buildPythonApplication rec {
  pname = "mcp-server-yahoo-realtime-search";
  inherit version src;

  pyproject = true;

  build-system = with pythonPkgs; [
    hatchling
  ];

  dependencies = with pythonPkgs; [
    httpx
    mcp
  ];

  # Disable tests for now - can enable once we know the test structure
  doCheck = false;

  meta = {
    description = "MCP server for Yahoo! JAPAN realtime search";
    homepage = "https://github.com/Hsky16/yahoo_realtime_search";
    license = lib.licenses.mit;
    mainProgram = "yahoo-realtime-search";
  };
}
