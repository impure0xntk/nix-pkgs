# TODO: consider to remove this and replace to nixpkgs after releasing NixOS 25.05
{ pkgs, prev, jre, writeShellScript, ... }:
prev.pmd.overrideAttrs(old: rec { # check support java version. In NixOS 25.05, supports java 20.
  # https://github.com/NixOS/nixpkgs/issues/381499#issue-2848786108
  version = "7.30.0";
  passthru.updateScript = writeShellScript "update-pmd" ''
    set -euo pipefail
    file="''${UPDATE_NIX_FILENAME:-pkgs/tree/pmd/default.nix}"
    case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
    old="''${UPDATE_NIX_OLD_VERSION:-}"
    latest="$(curl -fsSL https://api.github.com/repos/pmd/pmd/releases/latest | grep -o '"tag_name": *"[^"]*"' | head -n1 | cut -d\" -f4 | sed 's|^pmd_releases/||')"
    case "$latest" in *-SNAPSHOT|*SNAPSHOT*) echo "pmd: latest is a SNAPSHOT ($latest), refusing" >&2; exit 1;; esac
    [ -n "$latest" ] || { echo "pmd: failed to fetch latest tag" >&2; exit 1; }
    if [ "$latest" = "$old" ]; then echo "pmd: up to date ($latest)"; exit 0; fi
    sed -i "s/version = \"$old\"/version = \"$latest\"/" "$file"
    url="https://github.com/pmd/pmd/releases/download/pmd_releases/$latest/pmd-dist-$latest-bin.zip"
    h="$(nix-prefetch-url "$url")"
    sri="$(nix hash to-sri --type sha256 "$h")"
    python3 - "$file" "$sri" <<'PYEOF'
import pathlib, re, sys
f, sri = sys.argv[1], sys.argv[2]
t = pathlib.Path(f).read_text()
t2, n = re.subn(r"(url = \"[^\"]*pmd-dist-[^\"]*\"[^}]*?hash = \")sha256-[A-Za-z0-9+/]+=\"", r"\g<1>" + sri + '\"', t, count=1)
assert n == 1, "hash line not found"
pathlib.Path(f).write_text(t2)
PYEOF
    echo "pmd: $old -> $latest"
  '';
  src = pkgs.fetchurl {
    url = "https://github.com/pmd/pmd/releases/download/pmd_releases/${version}/pmd-dist-${version}-bin.zip";
    hash = "sha256-FPvzTby1HoleJ8M4mM1tfp0CixzCKuI6XosQD3U4RG4=";
  };
  # Now for only IDE, so subcommands like cpd, etc.. cannot use.
  # If you want to use them, call makeWrapper as old,
  # but if call it, "pmd check" for IDE does not work.
  installPhase = ''
    runHook preInstall

    install -Dm755 bin/pmd $out/bin/pmd
    install -Dm644 lib/*.jar -t $out/lib/pmd
    install -Dm222 conf/* -t $out/conf

    wrapProgram $out/bin/pmd \
      --prefix PATH : ${jre}/bin \
      --set LIB_DIR $out/lib/pmd

    runHook postInstall
  '';
})
