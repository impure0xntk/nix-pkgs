{ pkgs, lib, writeShellScript, ... }:
pkgs.stdenv.mkDerivation {
  pname = "pinentry-wsl-ps1-wsl2";
  version = "0.2.0-wsl2-patched";

  src = pkgs.fetchFromGitHub {
    owner = "diablodale";
    repo = "pinentry-wsl-ps1";
    rev = "4fc6ea16270c9c2f2d9daeae1ba4aa0d868d1b2a";
    hash = "sha256-nAK3GwVYOOghFVf9Yj5zFOcVeFfSsW5fHy6rfH+edAs=";
  };

  nativeBuildInputs = [ pkgs.makeWrapper ];

  patches = [
    # WSL 2 systemd patch
    (pkgs.fetchpatch {
      url = "https://github.com/diablodale/pinentry-wsl-ps1/pull/18.patch";
      hash = "sha256-TtUMi49Hlsl8FwZuMh71ySTudB6kNdJ4808kVfIFK4Y=";
    })
  ];

  installPhase = ''
    src="pinentry-wsl-ps1.sh"
    dest="$out/bin/pinentry"

    install -D "$src" "$dest"
    patchShebangs $dest
    wrapProgram $dest \
      --set PATH ${
        lib.makeBinPath (
          with pkgs;
          [
            coreutils
            gnugrep
            iproute2
          ]
        )
      }:/mnt/c/Windows/System32/WindowsPowerShell/v1.0
  '';

  passthru.updateScript = writeShellScript "update-pinentry-wsl-ps1" ''
    set -euo pipefail
    file="''${UPDATE_NIX_FILENAME:-pkgs/tree/pinentry-wsl-ps1/default.nix}"
    case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
    old="''${UPDATE_NIX_OLD_VERSION:-}"
    latest="$(curl -fsSL https://api.github.com/repos/diablodale/pinentry-wsl-ps1/commits/HEAD | grep -o '"sha": *"[0-9a-f]*"' | head -n1 | cut -d\" -f4)"
    [ -n "$latest" ] || { echo "pinentry-wsl-ps1: failed to fetch HEAD" >&2; exit 1; }
    cur="$(grep -o 'rev = "[0-9a-f]*"' "$file" | head -n1 | cut -d\" -f2)"
    if [ "$latest" = "$cur" ]; then echo "pinentry-wsl-ps1: up to date ($cur)"; exit 0; fi
    date="$(curl -fsSL https://api.github.com/repos/diablodale/pinentry-wsl-ps1/commits/$latest | grep -o '"date": *"[0-9-]*T' | head -n1 | cut -d\" -f4 | cut -dT -f1)"
    [ -n "$date" ] || date="$(date -I)"
    newver="0-unstable-$date"
    sed -i "s/version = \"$old\"/version = \"$newver\"/" "$file"
    sed -i "s/rev = \"$cur\"/rev = \"$latest\"/" "$file"
    url="https://github.com/diablodale/pinentry-wsl-ps1/archive/$latest.tar.gz"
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
    echo "pinentry-wsl-ps1: $old -> $newver (rev $latest)"
  '';
  meta = with lib; {
    description = "GUI for GPG within Windows Subsystem for Linux";
    homepage = "https://github.com/diablodale/pinentry-wsl-ps1";
    license = licenses.mpl20;
  };
}
