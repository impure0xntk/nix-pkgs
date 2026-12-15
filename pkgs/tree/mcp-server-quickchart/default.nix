{
  pkgs,
  lib,
  writeShellScript,
  ...
}:
pkgs.buildNpmPackage rec {
  pname = "mcp-server-quickchart";
  version = "1.0.6"; # no tags, from commit message.
  src = pkgs.fetchFromGitHub {
    owner = "GongRzhe";
    repo = "Quickchart-MCP-Server";
    rev = "aba9fd76df247fd545e05f295274cb9e4ae456e8";
    hash = "sha256-g3s1ZYzMcZ5JfKCeUAO/qpucT8fGplwMwOew+P+8tq4=";
  };

  npmDeps = pkgs.importNpmLock {
    npmRoot = src;
  };

  npmConfigHook = pkgs.importNpmLock.npmConfigHook;

  nativeBuildInputs = with pkgs; [
    typescript
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    cp -r node_modules $out/
    cp -r build $out/
    echo '#!${pkgs.bash}/bin/bash' > $out/bin/mcp-server-quickchart
    echo "export NODE_PATH=$out/node_modules; ${pkgs.nodejs}/bin/node $out/build/index.js \"\$@\"" >> $out/bin/mcp-server-quickchart
    chmod +x $out/bin/mcp-server-quickchart
    
    runHook postInstall
  '';

  dontCheckForBrokenSymlinks = true;

  passthru.updateScript = writeShellScript "update-mcp-server-quickchart" ''
    set -euo pipefail
    file="''${UPDATE_NIX_FILENAME:-pkgs/tree/mcp-server-quickchart/default.nix}"
    case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
    old="''${UPDATE_NIX_OLD_VERSION:-}"
    latest="$(curl -fsSL https://api.github.com/repos/GongRzhe/Quickchart-MCP-Server/commits/HEAD | grep -o '"sha": *"[0-9a-f]*"' | head -n1 | cut -d\" -f4)"
    [ -n "$latest" ] || { echo "mcp-server-quickchart: failed to fetch HEAD" >&2; exit 1; }
    cur="$(grep -o 'rev = "[0-9a-f]*"' "$file" | head -n1 | cut -d\" -f2)"
    if [ "$latest" = "$cur" ]; then echo "mcp-server-quickchart: up to date ($cur)"; exit 0; fi
    date="$(curl -fsSL https://api.github.com/repos/GongRzhe/Quickchart-MCP-Server/commits/$latest | grep -o '"date": *"[0-9-]*T' | head -n1 | cut -d\" -f4 | cut -dT -f1)"
    [ -n "$date" ] || date="$(date -I)"
    newver="0-unstable-$date"
    sed -i "s/version = \"$old\"/version = \"$newver\"/" "$file"
    sed -i "s/rev = \"$cur\"/rev = \"$latest\"/" "$file"
    url="https://github.com/GongRzhe/Quickchart-MCP-Server/archive/$latest.tar.gz"
    h="$(nix-prefetch-url "$url")"
    sri="$(nix hash to-sri --type sha256 "$h")"
    python3 - "$file" "$sri" <<'PYEOF'
import pathlib, re, sys
f, sri = sys.argv[1], sys.argv[2]
t = pathlib.Path(f).read_text()
t2, n = re.subn(r"(rev = \"[^\"]+\"[^}]*?hash = \")sha256-[A-Za-z0-9+/]+=\"", r"\g<1>" + sri + '\"', t, count=1)
assert n == 1, "hash line not found"
pathlib.Path(f).write_text(t2)
PYEOF
    echo "mcp-server-quickchart: $old -> $newver (rev $latest)"
  '';
  meta = {
    description = "A visualization Model Context Protocol server for generating 25+ visual charts using @antvis.";
    homepage = "https://github.com/antvis/mcp-server-chart";
    license = lib.licenses.mit;
    mainProgram = "mcp-server-quickchart";
  };
}