{
  pkgs,
  lib,
  writeShellScript,
  ...
}:
pkgs.stdenv.mkDerivation rec {
  pname = "mcp-server-investor-agent";
  version = "0-unstable-2026-12-30";

  src = pkgs.fetchFromGitHub {
    owner = "ferdousbhai";
    repo = "investor-agent";
    rev = "6140f945d87b3520660f54bd339efe3d66d89334"; # 2026-12-30
    hash = "sha256-pDFgliyNzNe8+hY/qVgewPKluD2SD7ebun79NqPEOtQ=";
  };
  pnpm = pkgs.pnpm_11;

  pnpmDeps = pkgs.fetchPnpmDeps {
    inherit
      pname
      version
      src
      pnpm
      ;
    fetcherVersion = 4;
    hash = "sha256-0rUAbMXAt8USQ6EhDn91ARn6r0WBS54vudLs6GuPvl8=";
  };

  nativeBuildInputs = with pkgs; [
    nodejs
    pnpm
    pnpmConfigHook
    typescript
  ];

  buildPhase = ''
    runHook preBuild

    pnpm -C . exec tsc -p . --noEmit
    pnpm -C . build

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    cp -r node_modules $out/
    cp -r dist $out/
    echo '#!${pkgs.bash}/bin/bash' > $out/bin/investor-agent
    echo "export NODE_PATH=$out/node_modules; ${pkgs.nodejs}/bin/node $out/dist/index.js \"\$@\"" >> $out/bin/investor-agent
    chmod +x $out/bin/investor-agent

    runHook postInstall
  '';

  passthru.updateScript = writeShellScript "update-mcp-server-investor-agent" ''
        set -euo pipefail
        file="''${UPDATE_NIX_FILENAME:-pkgs/tree/mcp-server-investor-agent/default.nix}"
        case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
        old="''${UPDATE_NIX_OLD_VERSION:-}"
        latest="$(curl -fsSL https://api.github.com/repos/ferdousbhai/investor-agent/commits/HEAD | grep -o '"sha": *"[0-9a-f]*"' | head -n1 | cut -d\" -f4)"
        [ -n "$latest" ] || { echo "mcp-server-investor-agent: failed to fetch HEAD" >&2; exit 1; }
        cur="$(grep -o 'rev = "[0-9a-f]*"' "$file" | head -n1 | cut -d\" -f2)"
        if [ "$latest" = "$cur" ]; then echo "mcp-server-investor-agent: up to date ($cur)"; exit 0; fi
        date="$(curl -fsSL https://api.github.com/repos/ferdousbhai/investor-agent/commits/$latest | grep -o '"date": *"[0-9-]*T' | head -n1 | cut -d\" -f4 | cut -dT -f1)"
        [ -n "$date" ] || date="$(date -I)"
        newver="0-unstable-$date"
        sed -i "s/version = \"$old\"/version = \"$newver\"/" "$file"
        sed -i "s/rev = \"$cur\"/rev = \"$latest\"/" "$file"
        url="https://github.com/ferdousbhai/investor-agent/archive/$latest.tar.gz"
        h="$(nix-prefetch-url --unpack "$url")"
        sri="$(nix hash to-sri --type sha256 "$h")"
        python3 - "$file" "$sri" <<'PYEOF'
    import pathlib, re, sys
    f, sri = sys.argv[1], sys.argv[2]
    t = pathlib.Path(f).read_text()
    t2, n = re.subn(r"(rev = \"[^\"]+\"[^}]*?hash = \")sha256-[A-Za-z0-9+/]+=\"", r"\g<1>" + sri + '\"', t, count=1)
    assert n == 1, "hash line not found"
    pathlib.Path(f).write_text(t2)
    PYEOF
        echo "mcp-server-investor-agent: $old -> $newver (rev $latest)"
  '';
  meta = {
    description = "A Model Context Protocol server for building an investor agent";
    homepage = "https://github.com/ferdousbhai/investor-agent";
    license = lib.licenses.mit;
    mainProgram = "investor-agent";
  };
}
