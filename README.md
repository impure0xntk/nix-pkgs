# nix-pkgs

Custom package collection (`pkgs/tree/*/default.nix`) published as
an overlay by this flake.

## Updating packages (nix-update)

Most packages carry a `passthru.updateScript`. Run updates from
this submodule root:

```bash
cd submodules/nix-pkgs

# Latest version (tagged repos, standard updateScript)
nix-update --flake <package>

# Pin a specific version
nix-update --flake --version <version> <package>

# Run passthru.updateScript instead (extraArgs and custom scripts
# only take effect this way)
nix-update --flake -u <package>
```

### Why a `packages` output exists

Plain `nix-update --flake` only resolves `packages.<system>.*` /
`legacyPackages.<system>.*`. These packages live under
`overlays.<system>.my.*`, so they are unreachable that way.
`flake.nix` therefore exposes the same package set as `packages`,
which makes the commands above work.

The raw derivations are exposed (not a `symlinkJoin` wrapper) so
that version and hash source positions still point into
`default.nix`; wrapping would break in-place rewriting.

### updateScript classes (34 `passthru.updateScript` + 3 nested
`updateScript` = 37 total)

- Standard (`nix-update-script { }`): UMLDoclet, ghqr, infer,
  jattach, jspy, memos, mcp-server-azure-devops,
  mcp-server-caldav, mcp-server-devtools, mcp-server-mysql,
  mcp-server-rss, mcp-server-vscode, mcp-superassistant-proxy,
  multistack, oculix, supergateway, tunnel-client,
  vsix-audit, wsl-notify-send, zvec-grep
- `--url` (the src URL does not reveal the repo): byteman
- `--url` + `--version-regex`: jvm-tools (tags look like
  `jvmtool-umbrella-pom-<version>`)
- `--version unstable` (tracks rc releases): utopia
- Custom `writeShellScript` (nix-update cannot handle these,
  or `--version branch` would overwrite a hand-written version
  with `0-unstable-<date>`):
    - `agentgateway`: fetches the GitHub latest tag and refreshes
      both per-arch hashes
    - `jetbrains-central-cli`: no public repo, so
      `UPDATE_VERSION=<version>` must be given manually
    - `spoon`: GitHub tags lead with betas, so only stable tags
      are taken; the jar comes from Maven Central
    - Rev-pinned, no tags (version becomes `0-unstable-<date>`,
      rev and source hash follow): mcp-server-investor-agent,
      mcp-server-quickchart, pinentry-wsl-ps1, mcpfs,
      zed-extension-xml-language-server,
      vscode-extension-codespell-extension,
      vscode-extension-mpls-vscode-client
    - Tag-following but the version position lives outside
      `default.nix` (zed builder) or the attribute path does not
      resolve through flake `packages` (`vscode-extensions.*`):
      zed-extension-codespell-language-server,
      vscode-extension-codebook-vscode. The zed builder reports
      its own `src` position, so `nix-update` path sanitization
      throws before any script runs; run those two by building
      `passthru.updateScript` and executing it with
      `UPDATE_NIX_OLD_VERSION` set, or via
      `nix-update --flake --override-filename <file> -u <pkg>`
    - `memos-web`: rev/tag and both `version` lines share one
      literal, so one rewrite keeps them in sync (refresh the
      pnpmDeps hash manually if the lockfile changed)
    - `pmd`: the standard fetcher reads the tag verbatim
      (`pmd_releases/7.31.0-SNAPSHOT`), which is not a version;
      strip the prefix and skip SNAPSHOT releases

Custom scripts expect `UPDATE_NIX_FILENAME` and
`UPDATE_NIX_OLD_VERSION` (set by nix-update when it calls
`passthru.updateScript`; pass them manually for direct runs).

### Packages without an updateScript

- Inherit upstream `passthru` (uv2nix / python-overlay):
  headroom-ai, mcp-server-arxiv, mcp-server-edgartools,
  mcp-server-yfinance, etc.
- Java overlay packages with unusual version schemes:
  azul-mission-control, maven-350, maven-customized, mvnd,
  zulujre_minimal, umlgraph
- Local-only / snapshot packages: git-gtr, infer-java,
  nix-sandbox-mcp, oci-bastion-proxy, tailguard, textlint-all,
  vim-tiny-customized, wait-for-it, wslsudo
- Version pinned on purpose: yguard (4.0.0; 5.x no longer ships
  the jar-with-dependencies artifact this package installs)
- Directories without `default.nix`: hatchdoor,
  fetch-yarn-deps-behind-proxy (`.bak` only)

Because `fetch-yarn-deps-behind-proxy` has no `default.nix`,
evaluating all of `packages.*` fails; single attributes still
evaluate and build fine.

## Building

```bash
cd submodules/nix-pkgs
nix build --impure ".#packages.x86_64-linux.<package>"
```
