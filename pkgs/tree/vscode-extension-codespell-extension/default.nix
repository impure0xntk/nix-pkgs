{ pkgs, lib, writeShellScript, ... }:
let
  vsix = pkgs.stdenv.mkDerivation (finalAttrs: {
    name = "vscode-codespell-extension-${finalAttrs.version}.vsix";
    pname = "vscode-codespell-extension-vsix";
    version = "0.1.0";

    src = pkgs.fetchFromGitHub {
      owner = "impure0xntk";
      repo = "vscode-codespell-extension";
      rev = "42f17944afa7fbf663bbb060d195705126f978f0";
      hash = "sha256-SOdaEgWjNdmI9cQQL+pP9YDiDlWwS32ow5Mks61xekU=";
    };
    nativeBuildInputs = with pkgs; [
      nodejs
      npmHooks.npmConfigHook
      typescript
      vsce

      python3
      pkg-config
    ];
    buildInputs = with pkgs; [
      libsecret
    ];

    npmDeps = pkgs.fetchNpmDeps {
      name = "${finalAttrs.pname}-npm-deps";
      inherit (finalAttrs) src;
      hash = "sha256-t14vm1TebFgJ8dw3BCuEAQHSpuOYDgM+g+ZPgasz5WE=";
    };
    strictDeps = true;

    buildPhase = ''
      runHook preBuild

      npm run build
      npm run package

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      cp ./codespell.vsix $out
      runHook postInstall
    '';
  });
in
pkgs.vscode-utils.buildVscodeExtension (finalAttrs: rec {
  pname = "codespell-extension";
  inherit (finalAttrs.src) version;

  src = vsix;

  vscodeExtPublisher = "impure0xntk";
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
    updateScript = writeShellScript "update-vscode-extension-codespell-extension" ''
      set -euo pipefail
      file="''${UPDATE_NIX_FILENAME:-pkgs/tree/vscode-extension-codespell-extension/default.nix}"
      case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
      old="''${UPDATE_NIX_OLD_VERSION:-}"
      latest="$(curl -fsSL https://api.github.com/repos/impure0xntk/vscode-codespell-extension/commits/HEAD | grep -o '"sha": *"[0-9a-f]*"' | head -n1 | cut -d\" -f4)"
      [ -n "$latest" ] || { echo "codespell-extension: failed to fetch HEAD" >&2; exit 1; }
      cur="$(grep -o 'rev = "[0-9a-f]*"' "$file" | head -n1 | cut -d\" -f2)"
      if [ "$latest" = "$cur" ]; then echo "codespell-extension: up to date ($cur)"; exit 0; fi
      date="$(curl -fsSL https://api.github.com/repos/impure0xntk/vscode-codespell-extension/commits/$latest | grep -o '"date": *"[0-9-]*T' | head -n1 | cut -d\" -f4 | cut -dT -f1)"
      [ -n "$date" ] || date="$(date -I)"
      newver="0-unstable-$date"
      sed -i "s/version = \"$old\"/version = \"$newver\"/" "$file"
      sed -i "s/rev = \"$cur\"/rev = \"$latest\"/" "$file"
      url="https://github.com/impure0xntk/vscode-codespell-extension/archive/$latest.tar.gz"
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
      echo "codespell-extension: $old -> $newver (rev $latest)"
    '';
  };

  meta = with lib; {
    description = "A Visual Studio Code extension with support for the codespell spell checker and fixer.";
    homepage = "https://github.com/impure0xntk/vscode-codespell-extension";
    license = licenses.asl20;
    platforms = platforms.all;
  };
})
