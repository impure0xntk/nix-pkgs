{
  pkgs,
  lib,
  ...
}:
let
  # To pin mcp (1.x): server uses mcp.server.fastmcp, which current
  # nixpkgs ships as 2.x, so use the same pinned rev as arxiv/yfinance.
  pythonRev = pkgs.multiverse.revOf "python3" "3.14.7";
  pythonPkgs = (pkgs.multiverse.at pythonRev).python3Packages;

  # In-tree RSS-backed server (server.py in this directory), replacing the
  # goncaloaguer/unofficial-google-trends-mcp + trendspy 0.1.6 stack.
  # trendspy's _get() drops connection errors and then calls
  # .raise_for_status() on None, surfacing as
  # "Google Trends request failed (... NoneType)" whenever the
  # batchexecute upstream is unreachable. This server instead reads
  # Google's public RSS feed directly: no API key, one GET per geo,
  # and plain errors when the feed is unreachable.
  version = "1.0.0";
in
pythonPkgs.buildPythonApplication {
  pname = "mcp-server-google-trends";
  inherit version;

  src = ./.;

  format = "other";

  dontBuild = true;

  dependencies = with pythonPkgs; [
    mcp
    requests
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/${pythonPkgs.python.sitePackages}
    cp server.py $out/${pythonPkgs.python.sitePackages}/

    mkdir -p $out/bin
    cat > $out/bin/mcp-server-google-trends <<EOF
    #!${pythonPkgs.python.interpreter}
    import sys
    sys.path.insert(0, "$out/${pythonPkgs.python.sitePackages}")
    import os
    os.environ.setdefault("MCP_TRANSPORT", "stdio")
    from server import *  # noqa: F401,F403
    if __name__ == "__main__":
        import server as _server
        _server.mcp.run(transport="stdio")
    EOF
    chmod +x $out/bin/mcp-server-google-trends

    runHook postInstall
  '';

  # server.py starts an MCP stdio listener on import; never import it
  # during a check.
  doCheck = false;

  meta = {
    description = "Google Trends MCP server (official RSS feed: trending searches by geo, no API key)";
    homepage = "https://trends.google.com/trending/rss";
    license = lib.licenses.mit;
    mainProgram = "mcp-server-google-trends";
  };
}
