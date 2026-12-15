# agentgateway, MCP-focused gateway from agentgateway/agentgateway.
# Upstream publishes prebuilt static binaries (musl) per release, so
# derivation only unpacks and installs the matching binary instead
# of building the large Rust workspace from source.
#
# Update: bump `version` and both `hash` values. Hashes are the
# release `.sha256` files converted to SRI.

{
  lib,
  stdenvNoCC,
  fetchurl,
  writeShellScript,
  ...
}:

let
  version = "1.8.1";
  baseUrl = "https://github.com/agentgateway/agentgateway/releases/download/v${version}";
  urls = {
    x86_64-linux = {
      url = "${baseUrl}/agentgateway-linux-amd64";
      hash = "sha256-ae0RnXlLdy6uq4TnOEBDqFV8OzNsehmIKErWglSbsZE=";
    };
    aarch64-linux = {
      url = "${baseUrl}/agentgateway-linux-arm64";
      hash = "sha256-yAZVhZZHRARoZ5+TZEUDhgrCMgFuvaVzZNtXz8IsSl4=";
    };
  };
  system = stdenvNoCC.hostPlatform.system;
in
stdenvNoCC.mkDerivation {
  pname = "agentgateway";
  inherit version;

  src = fetchurl (urls.${system} or (throw "agentgateway: unsupported system ${system}"));

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/agentgateway
    runHook postInstall
  '';

  passthru.updateScript = writeShellScript "update-agentgateway" ''
    set -euo pipefail
    file="''${UPDATE_NIX_FILENAME:-pkgs/tree/agentgateway/default.nix}"
    # Normalize to a path relative to the git repository root
    case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
    old="''${UPDATE_NIX_OLD_VERSION:-}"
    latest="$(curl -fsSL https://api.github.com/repos/agentgateway/agentgateway/releases/latest | sed -n 's/.*"tag_name": *"v\(.*\)".*/\1/p' | head -n1)"
    [ -n "$latest" ] || { echo "agentgateway: failed to fetch latest tag" >&2; exit 1; }
    if [ "$latest" = "$old" ]; then echo "agentgateway: up to date ($latest)"; exit 0; fi
    sed -i "s/version = \"$old\"/version = \"$latest\"/" "$file"
    for arch in x86_64-linux aarch64-linux; do
      case "$arch" in x86_64-linux) a=amd64;; *) a=arm64;; esac
      url="https://github.com/agentgateway/agentgateway/releases/download/v$latest/agentgateway-linux-$a"
      h="$(nix-prefetch-url "$url")"
      sri="$(nix hash to-sri --type sha256 "$h")"
      # Replace the hash line inside the arch block
      python3 - "$file" "$arch" "$sri" <<'PYEOF'
import pathlib, re, sys
f, arch, sri = sys.argv[1], sys.argv[2], sys.argv[3]
t = pathlib.Path(f).read_text()
pat = re.compile(r"(" + re.escape(arch) + r" = \{[^}]*?hash = \")sha256-[A-Za-z0-9+/]+=")
t2, n = pat.subn(r"\g<1>" + sri + '"', t, count=1)
assert n == 1, f"hash line not found: {arch}"
pathlib.Path(f).write_text(t2)
PYEOF
    done
    echo "agentgateway: $old -> $latest"
  '';
  meta = {
    description = "Open source agent gateway (MCP aggregation used here, LLM/A2A omitted)";
    homepage = "https://github.com/agentgateway/agentgateway";
    license = lib.licenses.asl20;
    mainProgram = "agentgateway";
    platforms = lib.platforms.linux;
  };
}
