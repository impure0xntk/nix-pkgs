# To pin bun.nix, use specific version: not pkgs.unstable.codebook.version
{pkgs, lib, writeShellScript, ...}:
let
  version = "0.4.1";
  src = pkgs.fetchFromGitHub {
    owner = "blopker";
    repo = "codebook";
    rev = "v${version}";
    hash = "sha256-+tjUqo5NO1cVMW2x7eKBw8PpPVvCtURCX/+pHKWT9Z4=";
  };

  vsix = pkgs.stdenv.mkDerivation (finalAttrs: {
    name = "codebook-vscode-${finalAttrs.version}.vsix";
    pname = "codebook-vscode-vsix";
    inherit version;

    src = "${src}/editors/vscode";

    nativeBuildInputs = with pkgs; [
      nodejs
      bun
      typescript
      esbuild
      vsce

      bun2nix.hook
    ];
    bunDeps = pkgs.bun2nix.fetchBunDeps {
      # Use static pinning: cannot build if uses dynamic such as runCommand.
      bunNix = ./bun.nix;
    };

    strictDeps = true;

    buildPhase = ''
      bun run build
      npm run package
    '';

    installPhase = ''
      cp ./codebook-vscode-0.0.1.vsix $out
    '';
  });
in
pkgs.vscode-utils.buildVscodeExtension (finalAttrs: rec {
  pname = "codebook-vscode";
  inherit (finalAttrs.src) version;

  src = vsix;

  vscodeExtPublisher = "blopker";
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
    updateScript = writeShellScript "update-vscode-extension-codebook-vscode" ''
      set -euo pipefail
      file="''${UPDATE_NIX_FILENAME:-pkgs/tree/vscode-extension-codebook-vscode/default.nix}"
      case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
      old="''${UPDATE_NIX_OLD_VERSION:-}"
      latest="$(curl -fsSL https://api.github.com/repos/blopker/codebook/releases/latest | grep -o '"tag_name": *"v[^"]*"' | head -n1 | cut -d\" -f4 | sed 's/^v//')"
      [ -n "$latest" ] || { echo "codebook-vscode: failed to fetch latest tag" >&2; exit 1; }
      if [ "$latest" = "$old" ]; then echo "codebook-vscode: up to date ($latest)"; exit 0; fi
      sed -i "s/version = \"$old\"/version = \"$latest\"/" "$file"
      url="https://github.com/blopker/codebook/archive/v$latest.tar.gz"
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
      echo "codebook-vscode: $old -> $latest"
    '';
  };

  meta = with lib; {
    description = "A fast, code-aware spell checker — built for code, not prose.";
    homepage = "https://github.com/blopker/codebook/tree/main/editors/vscode";
    license = licenses.mit;
    platforms = platforms.all;
  };
})