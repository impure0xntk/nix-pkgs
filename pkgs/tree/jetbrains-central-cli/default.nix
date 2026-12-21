# JetBrains Central CLI, the CLI half of JetBrains Air. It ships a loopback
# reverse proxy (the "Air Gateway" the 2026-08 early access wrote about) that
# wires Claude Code, Codex, Gemini CLI, Junie CLI and Pi to JetBrains AI
# Platform credits. Earlier builds of the same product were named `wire`, then
# `jbcentral`, and the binary name followed those renames.
#
# The upstream archive already contains a statically linked Go binary, so this
# derivation only unpacks it.
#
# Update: bump `version`, then refresh each `hash` with
#   nix-prefetch-url --unpack <url>
{
  lib,
  prev,
  uvPkgs,
  stdenvNoCC,
  fetchzip,
  writeShellScript,
  ...
}:

let
  system = stdenvNoCC.hostPlatform.system;
  version = "2.13.0";

  # Upstream path is {prog}/{version}/{prog}_{version}_linux_{arch}.tar.gz,
  # where the arch string is JetBrains' own (uname -m verbatim) and there is no
  # darwin build for this CLI.
  baseUrl = "https://jetbrains-central-cli.s3.eu-west-1.amazonaws.com/central/${version}";

  urls = {
    x86_64-linux = {
      url = "${baseUrl}/central_${version}_linux_x86_64.tar.gz";
      hash = "sha256-ruGzr70QtdUTRoVGx0m6n9k7yiHyjXUxTeKYDwg3Kdo=";
    };
    aarch64-linux = {
      url = "${baseUrl}/central_${version}_linux_arm64.tar.gz";
      hash = "sha256-JVXpM4ggRCEvkJHXyBRIAj7FsOqdHjSLYTM75d5b3mo=";
    };
  };
in
stdenvNoCC.mkDerivation {
  pname = "jetbrains-central-cli";
  inherit version;

  # fetchzip downloads and unpacks in one step, so the hashes are recursive
  # hashes of the extracted tree (nix-prefetch-url --unpack).
  src = fetchzip (
    urls.${system} or (throw "jetbrains-central-cli: unsupported system ${system}")
    // {
      # The archive is flat (`central` and `README.md` at the root), so there
      # is no single root directory to strip.
      stripRoot = false;
    }
  );

  installPhase = ''
    runHook preInstall

    install -Dm755 central $out/bin/central
    install -Dm644 README.md $out/share/doc/jetbrains-central-cli/README.md

    runHook postInstall
  '';

  passthru.updateScript = writeShellScript "update-jetbrains-central-cli" ''
    set -euo pipefail
    file="''${UPDATE_NIX_FILENAME:-pkgs/tree/jetbrains-central-cli/default.nix}"
    case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
    old="''${UPDATE_NIX_OLD_VERSION:-}"
    # JetBrains has no public repository, so UPDATE_VERSION is required
    latest="''${UPDATE_VERSION:?set UPDATE_VERSION=<version> (e.g. UPDATE_VERSION=1.12.0)}"
    if [ "$latest" = "$old" ]; then echo "jetbrains-central-cli: up to date ($latest)"; exit 0; fi
    sed -i "s/version = \"$old\"/version = \"$latest\"/" "$file"
    for arch in x86_64-linux aarch64-linux; do
      case "$arch" in x86_64-linux) a=x86_64;; *) a=arm64;; esac
      url="https://jetbrains-central-cli.s3.eu-west-1.amazonaws.com/central/$latest/central_''${latest}_linux_$a.tar.gz"
      h="$(nix-prefetch-url --unpack "$url")"
      sri="$(nix hash to-sri --type sha256 "$h")"
      python3 - "$file" "$arch" "$sri" <<'PYEOF'
import pathlib, re, sys
f, arch, sri = sys.argv[1], sys.argv[2], sys.argv[3]
t = pathlib.Path(f).read_text()
pat = re.compile(r"(" + re.escape(arch) + r" = \{.*?hash = \")sha256-[A-Za-z0-9+/]+=", re.DOTALL)
t2, n = pat.subn(r"\g<1>" + sri + '"', t, count=1)
assert n == 1, f"hash line not found: {arch}"
pathlib.Path(f).write_text(t2)
PYEOF
    done
    echo "jetbrains-central-cli: $old -> $latest"
  '';
  meta = {
    description = "JetBrains Central CLI - Air Gateway local proxy routing AI coding agents through JetBrains AI Platform";
    longDescription = ''
      JetBrains Central CLI connects Claude Code, Codex, Gemini CLI, Junie
      CLI and Pi to JetBrains AI Platform credits. The bundled proxy runs on
      loopback and injects JetBrains authentication on the way out, so agents
      need no model-vendor API key and their own model pickers keep working.

      Login is OAuth 2.0 with PKCE against your JetBrains Account. Tokens are
      AES-256-GCM encrypted in ~/.jetbrains-central/tokens.enc with the key
      held in the system keyring, so a Secret Service provider (gnome-keyring,
      KWallet) must be reachable at runtime.

      The binary manages its own release track and self-updates, which needs a
      writable install prefix; the Nix store is read-only, so upgrading means
      bumping this derivation.
    '';
    homepage = "https://www.jetbrains.com/help/central-cli/";
    license = lib.licenses.unfree;
    mainProgram = "central";
    platforms = lib.platforms.linux;
  };
}
