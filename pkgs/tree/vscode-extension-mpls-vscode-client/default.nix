{ pkgs, lib, writeShellScript, ... }:
let
  vsix = pkgs.stdenv.mkDerivation (finalAttrs: {
    name = "mpls-vscode-client-${finalAttrs.version}.vsix";
    pname = "mpls-vscode-client-vsix";
    version = "0.1.0";

    src = pkgs.fetchFromGitHub {
      owner = "mhersson";
      repo = "mpls-vscode-client";
      rev = "1c18e172f092ccba88ccf88410979e44e67b671f"; # main @ 2025-05-26
      hash = "sha256-KCrgn2p6XrXgnE46lCabchZdbUx4E2nSAl2PZhZcf0E=";
    };
    nativeBuildInputs = with pkgs; [
      nodejs
      npmHooks.npmConfigHook
      typescript
      vsce
    ];

    npmDeps = pkgs.fetchNpmDeps {
      name = "${finalAttrs.pname}-npm-deps";
      inherit (finalAttrs) src;
      hash = "sha256-8HgpzKrlIWgdcGgvtwIU+0LK+xqnbX1zTSQxdjs1qtU=";
    };
    strictDeps = true;

    buildPhase = ''
      runHook preBuild

      npm run compile
      vsce package

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      cp ./mpls-vscode-client-$version.vsix $out
      runHook postInstall
    '';
  });
in
pkgs.vscode-utils.buildVscodeExtension (finalAttrs: rec {
  pname = "mpls-vscode-client";
  inherit (finalAttrs.src) version;

  src = vsix;

  vscodeExtPublisher = "mhersson";
  vscodeExtName = pname;
  vscodeExtUniqueId = "${vscodeExtPublisher}.${vscodeExtName}";

  nativeBuildInputs = with pkgs; [ unzip ];

  unpackPhase = ''
    runHook preUnpack

    mkdir source
    cd source
    unzip ${src}

    runHook postUnpack
  '';

  passthru = {
    vsix = finalAttrs.src; # for code-install-extensions
    updateScript = writeShellScript "update-vscode-extension-mpls-vscode-client" ''
      set -euo pipefail
      file="''${UPDATE_NIX_FILENAME:-pkgs/tree/vscode-extension-mpls-vscode-client/default.nix}"
      case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
      old="''${UPDATE_NIX_OLD_VERSION:-}"
      latest="$(curl -fsSL https://api.github.com/repos/mhersson/mpls-vscode-client/commits/HEAD | grep -o '"sha": *"[0-9a-f]*"' | head -n1 | cut -d\" -f4)"
      [ -n "$latest" ] || { echo "mpls-vscode-client: failed to fetch HEAD" >&2; exit 1; }
      cur="$(grep -o 'rev = "[0-9a-f]*"' "$file" | head -n1 | cut -d\" -f2)"
      if [ "$latest" = "$cur" ]; then echo "mpls-vscode-client: up to date ($cur)"; exit 0; fi
      date="$(curl -fsSL https://api.github.com/repos/mhersson/mpls-vscode-client/commits/$latest | grep -o '"date": *"[0-9-]*T' | head -n1 | cut -d\" -f4 | cut -dT -f1)"
      [ -n "$date" ] || date="$(date -I)"
      newver="0-unstable-$date"
      sed -i "s/version = \"$old\"/version = \"$newver\"/" "$file"
      sed -i "s/rev = \"$cur\"/rev = \"$latest\"/" "$file"
      url="https://github.com/mhersson/mpls-vscode-client/archive/$latest.tar.gz"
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
      echo "mpls-vscode-client: $old -> $newver (rev $latest)"
    '';
  };

  meta = with lib; {
    description = "VSCode extension for mpls";
    homepage = "https://github.com/mhersson/mpls-vscode-client";
    license = licenses.mit;
    platforms = platforms.all;
  };
})
