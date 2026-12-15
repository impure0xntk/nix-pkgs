# TODO: not working...WIP
{ pkgs, lib, writeShellScript, ... }:
pkgs.stdenv.mkDerivation rec {
  pname = "spoon";
  version = "11.5.0";
  src = pkgs.fetchurl {
    url = "https://repo1.maven.org/maven2/fr/inria/gforge/spoon/spoon-core/${version}/spoon-core-${version}-jar-with-dependencies.jar";
    hash = "sha256-rn84p0WWG1Oy1TPMWN358OEOWJk0K9gJrTI/ZG09Mg4=";
  };
  buildInputs = with pkgs; [
    temurin-bin-21
    fontconfig
  ];
  nativeBuildInputs = [ pkgs.makeWrapper ];
  phases = [ "installPhase" ];
  installPhase = ''
    mkdir -p $out/{bin,share}
    cp $src $out/share/spoon.jar

    makeWrapper "${pkgs.temurin-bin-21}/bin/java" $out/bin/spoon \
      --set JAVA_HOME "${pkgs.temurin-bin-21}" \
      --set FONTCONFIG_FILE "${pkgs.fontconfig.out}/etc/fonts/fonts.conf" \
      --add-flags "-classpath $out/share/spoon.jar" \
      --add-flags "spoon.Launcher"
  '';
  # GitHub tags lead with betas, so only take stable tags; the jar comes from Maven Central
  passthru.updateScript = writeShellScript "update-spoon" ''
    set -euo pipefail
    file="''${UPDATE_NIX_FILENAME:-pkgs/tree/spoon/default.nix}"
    case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
    old="''${UPDATE_NIX_OLD_VERSION:-}"
    latest="$(curl -fsSL https://api.github.com/repos/INRIA/spoon/tags?per_page=100 | grep -o '\"name\": \"v[0-9][0-9.]*\"' | sed 's/.*\"v//;s/\"//' | sort -V | tail -n1)"
    [ -n "$latest" ] || { echo "spoon: failed to fetch version from GitHub tags" >&2; exit 1; }
    if [ "$latest" = "$old" ]; then echo "spoon: up to date ($latest)"; exit 0; fi
    sed -i "s/version = \"$old\"/version = \"$latest\"/" "$file"
    url="https://repo1.maven.org/maven2/fr/inria/gforge/spoon/spoon-core/$latest/spoon-core-$latest-jar-with-dependencies.jar"
    h="$(nix-prefetch-url "$url")"
    sri="$(nix hash to-sri --type sha256 "$h")"
    python3 - "$file" "$sri" <<'PYEOF'
import pathlib, re, sys
f, sri = sys.argv[1], sys.argv[2]
t = pathlib.Path(f).read_text()
t2, n = re.subn(r"hash = \"sha256-[A-Za-z0-9+/]+=[\"]", 'hash = "' + sri + '"', t, count=1)
assert n == 1, "hash line not found"
pathlib.Path(f).write_text(t2)
PYEOF
    echo "spoon: $old -> $latest"
  '';
  meta = with pkgs.lib; {
    homepage = "https://github.com/INRIA/spoon";
    description = "Spoon is a metaprogramming library to analyze and transform Java source code. 🥄 is made with ❤️, 🍻 and ✨. It parses source files to build a well-designed AST with powerful analysis and transformation API.";
    license = with licenses; [mit];
    platforms = platforms.linux;
  };
}
