{
  pkgs,
  lib,
  writeShellScript,
  ...
}:
let
  # rmcp 3.6.0 (and the fuser / reqwest 0.13 stack it pulls in) wants a much newer
  # rustc than the pinned `stable` one, so build with the `unstable` toolchain.
  rustPlatform = pkgs.unstable.rustPlatform;
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "mcpfs";
  version = "0.1.0-unstable-2026-12-01";

  src = pkgs.fetchFromGitHub {
    owner = "openai";
    repo = "mcpfs";
    rev = "48b359f59fb58b7d679594d42dadaa205fd2e62c";
    hash = "sha256-JeHOBBU4UNSXCQ30bze3LZvytxhf/f9EB46Dgu/JBHg=";
  };

  cargoHash = "sha256-hnTmLoD0sX/duNjiFwVYSSRg8quYDlX4wHlOF0AgqS4=";

  nativeBuildInputs = with pkgs.unstable; [
    pkg-config
    makeWrapper
  ];

  buildInputs = with pkgs.unstable; [
    openssl
  ];

  # virtiofs needs vhost-user headers to build and is only useful on a VM host;
  # fusefs is the local adapter that actually wraps an MCP server as a filesystem.
  cargoBuildFlags = [
    "-p"
    "mcpfs"
    "-p"
    "mcpfs-fusefs"
  ];

  # buildRustPackage runs `cargo test` with cargoTestFlags, which defaults to
  # cargoBuildFlags; the units worth running live in vfs and ioctl, not in the
  # two binary crates.
  cargoTestFlags = [
    "-p"
    "mcpfs"
    "-p"
    "mcpfs-fusefs"
    "-p"
    "mcpfs-ioctl"
    "-p"
    "mcpfs-vfs"
  ];

  # The unit tests spawn tests/mcp_server.py through python3; it uses the standard
  # library only, but /usr/bin/env python3 is not in the sandbox.
  nativeCheckInputs = with pkgs.unstable; [
    python3
  ];

  # vfs/src/tool/tests.rs shells out to a hardcoded /bin/bash, and linux_mount /
  # vhost_user need /dev/fuse and fusermount3. None are available in the sandbox.
  checkFlags = [
    "--skip=tool::tests::"
    "--skip=linux_mount"
    "--skip=vhost_user"
  ];

  # The mounted tool scripts are Bash, and fusefs shells out to fusermount3 to
  # (un)mount, so neither is reachable from the closure without an explicit PATH.
  postFixup = ''
    wrapProgram $out/bin/mcpfs-fusefs \
      --prefix PATH : ${lib.makeBinPath [ pkgs.unstable.bash ]}
  '';

  passthru.updateScript = writeShellScript "update-mcpfs" ''
    set -euo pipefail
    file="''${UPDATE_NIX_FILENAME:-pkgs/tree/mcpfs/default.nix}"
    case "$file" in /*) file="$(realpath --relative-to=. "$file" 2>/dev/null || echo "$file")";; esac
    old="''${UPDATE_NIX_OLD_VERSION:-}"
    latest="$(curl -fsSL https://api.github.com/repos/openai/mcpfs/commits/HEAD | grep -o '"sha": *"[0-9a-f]*"' | head -n1 | cut -d\" -f4)"
    [ -n "$latest" ] || { echo "mcpfs: failed to fetch HEAD" >&2; exit 1; }
    cur="$(grep -o 'rev = "[0-9a-f]*"' "$file" | head -n1 | cut -d\" -f2)"
    if [ "$latest" = "$cur" ]; then echo "mcpfs: up to date ($cur)"; exit 0; fi
    date="$(curl -fsSL https://api.github.com/repos/openai/mcpfs/commits/$latest | grep -o '"date": *"[0-9-]*T' | head -n1 | cut -d\" -f4 | cut -dT -f1)"
    [ -n "$date" ] || date="$(date -I)"
    newver="0-unstable-$date"
    sed -i "s/version = \"$old\"/version = \"$newver\"/" "$file"
    sed -i "s/rev = \"$cur\"/rev = \"$latest\"/" "$file"
    url="https://github.com/openai/mcpfs/archive/$latest.tar.gz"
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
    echo "mcpfs: $old -> $newver (rev $latest)"
  '';

  meta = {
    description = "Expose MCP servers as a read-only filesystem over FUSE";
    homepage = "https://github.com/openai/mcpfs";
    license = lib.licenses.asl20;
    mainProgram = "mcpfs-fusefs";
    platforms = lib.platforms.linux;
  };
})
