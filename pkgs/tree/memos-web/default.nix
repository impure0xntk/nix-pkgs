# TODO: remove after bumped memos in nixpkgs
{ pkgs, lib, writeShellScript, ... }:

let
  pnpm = pkgs.pnpm_11;
  src = pkgs.fetchFromGitHub {
    owner = "usememos";
    repo = "memos";
    rev = "26.11.3";
    hash = "sha256-R3Ui4y8wjZdaIuUrY6Bjuio4TGaZgnkFfRYV0xuR6n4=";
  };
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "memos-web";
  version = "26.11.3";
  inherit src;
  pnpmDeps = pkgs.fetchPnpmDeps {
    pname = "memos-web";
    version = "26.11.3";
    inherit pnpm src;
    sourceRoot = "${src.name}/web";
    fetcherVersion = 4;
    hash = "sha256-WZ+Qg7DOGGq26FJfKvKwwK8U0l+SsjCIY8akLPz22us=";
  };
  pnpmRoot = "web";
  nativeBuildInputs = [
    pkgs.nodejs
    pkgs.pnpmConfigHook
    pnpm
  ];
  buildPhase = ''
    runHook preBuild
    pnpm -C web build
    runHook postBuild
  '';
  installPhase = ''
    runHook preInstall
    cp -r web/dist $out
    runHook postInstall
  '';
  passthru.updateScript = writeShellScript "update-memos-web" ''
    set -euo pipefail
    file="''${UPDATE_NIX_FILENAME:-pkgs/tree/memos-web/default.nix}"
    case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
    old="''${UPDATE_NIX_OLD_VERSION:-}"
    latest="$(curl -fsSL https://api.github.com/repos/usememos/memos/releases/latest | grep -o '"tag_name": *"[^"]*"' | head -n1 | cut -d\" -f4)"
    [ -n "$latest" ] || { echo "memos-web: failed to fetch latest tag" >&2; exit 1; }
    if [ "$latest" = "$old" ]; then echo "memos-web: up to date ($latest)"; exit 0; fi
    sed -i "s/$old/$latest/g" "$file"
    url="https://github.com/usememos/memos/archive/$latest.tar.gz"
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
    echo "memos-web: $old -> $latest"
    echo "memos-web: refresh pnpmDeps hash manually if stale"
  '';
  meta = with lib; {
    homepage = "https://usememos.com";
    description = "memos frontend assets";
    license = licenses.mit;
    maintainers = [ ];
  };
}
