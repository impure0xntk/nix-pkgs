{
  pkgs,
  lib,
  writeShellScript,
  ...
}:
pkgs.buildZedRustExtension (finalAttrs: rec {
  name = "xml-language-server";
  version = "0.1.0";

  src = pkgs.fetchFromGitHub {
    owner = "impure0xntk";
    repo = "zed-${name}";
    rev = "ef1f98d1f7399712cdd731c228f1a589c6e3846e";
    hash = "sha256-uArl8NSaqqvVFw4lsf2O/OPM+MG74cBELzLe+zxLYZU=";
  };

  cargoHash = "sha256-5HULYrKFGMFa8t5BvBKmDIVk8Fjff8/6KQ6AOLyW2G0=";
  passthru.updateScript = writeShellScript "update-zed-extension-xml-language-server" ''
    set -euo pipefail
    file="''${UPDATE_NIX_FILENAME:-pkgs/tree/zed-extension-xml-language-server/default.nix}"
    case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
    old="''${UPDATE_NIX_OLD_VERSION:-}"
    latest="$(curl -fsSL https://api.github.com/repos/impure0xntk/zed-xml-language-server/commits/HEAD | grep -o '"sha": *"[0-9a-f]*"' | head -n1 | cut -d\" -f4)"
    [ -n "$latest" ] || { echo "zed-xml: failed to fetch HEAD" >&2; exit 1; }
    cur="$(grep -o 'rev = "[0-9a-f]*"' "$file" | head -n1 | cut -d\" -f2)"
    if [ "$latest" = "$cur" ]; then echo "zed-xml: up to date ($cur)"; exit 0; fi
    date="$(curl -fsSL https://api.github.com/repos/impure0xntk/zed-xml-language-server/commits/$latest | grep -o '"date": *"[0-9-]*T' | head -n1 | cut -d\" -f4 | cut -dT -f1)"
    [ -n "$date" ] || date="$(date -I)"
    newver="0-unstable-$date"
    sed -i "s/version = \"$old\"/version = \"$newver\"/" "$file"
    sed -i "s/rev = \"$cur\"/rev = \"$latest\"/" "$file"
    url="https://github.com/impure0xntk/zed-xml-language-server/archive/$latest.tar.gz"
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
    echo "zed-xml: $old -> $newver (rev $latest)"
  '';
})
