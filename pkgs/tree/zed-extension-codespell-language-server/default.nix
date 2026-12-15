{
  pkgs,
  lib,
  writeShellScript,
  ...
}:
pkgs.buildZedRustExtension (finalAttrs: rec {
  name = "codespell-language-server";
  version = "0.1.1";

  src = pkgs.fetchFromGitHub {
    owner = "impure0xntk";
    repo = "zed-${name}";
    rev = "v${version}";
    hash = "sha256-NzsHekhiWfguiwXeYqOR5DNexpWLdRjG0U0iQTaK71A=";
  };

  cargoHash = "sha256-4LUVYV6Y1n0n1Ve+Hk39OD6opkqGB7O3VGXogcdRGm0=";
  passthru.updateScript = writeShellScript "update-zed-extension-codespell-language-server" ''
    set -euo pipefail
    file="''${UPDATE_NIX_FILENAME:-pkgs/tree/zed-extension-codespell-language-server/default.nix}"
    case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
    old="''${UPDATE_NIX_OLD_VERSION:-}"
    latest="$(curl -fsSL https://api.github.com/repos/impure0xntk/zed-codespell-language-server/releases/latest | grep -o '"tag_name": *"v[^"]*"' | head -n1 | cut -d\" -f4 | sed 's/^v//')"
    [ -n "$latest" ] || { echo "zed-codespell: failed to fetch latest tag" >&2; exit 1; }
    if [ "$latest" = "$old" ]; then echo "zed-codespell: up to date ($latest)"; exit 0; fi
    sed -i "s/version = \"$old\"/version = \"$latest\"/" "$file"
    sed -i "s/rev = \"v$old\"/rev = \"v$latest\"/" "$file"
    url="https://github.com/impure0xntk/zed-codespell-language-server/archive/v$latest.tar.gz"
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
    echo "zed-codespell: $old -> $latest"
  '';
})
