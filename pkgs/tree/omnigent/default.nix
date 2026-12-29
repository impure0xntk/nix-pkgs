# Omnigent 0.27.0 is a pure Python meta-harness. The release wheel ships a
# prebuilt web UI, so no Node/pnpm toolchain is needed at build time.

{
  pkgs,
  lib,
  ...
}:

let
  py = pkgs.python312.pkgs;

  wheel =
    url: hash:
    pkgs.fetchurl {
      inherit url hash;
    };

  # Replace dependencies before building each Python package. The override
  # receives package arguments (not the derivation), so it cannot collide with
  # stdenv's env attributes.
  replaceDeps =
    replacements: deps:
    map (
      dep:
      if lib.isDerivation dep && dep ? pname && replacements ? ${dep.pname} then
        replacements.${dep.pname}
      else if
        lib.isDerivation dep
        && dep ? overridePythonAttrs
        && (dep ? dependencies || dep ? buildInputs || dep ? propagatedBuildInputs)
      then
        let
          replaceList =
            name:
            if dep ? ${name} && lib.isList dep.${name} then
              let
                updated = replaceDeps replacements dep.${name};
              in
              {
                value = updated;
                changed = updated != dep.${name};
              }
            else if dep ? ${name} then
              {
                value = dep.${name};
                changed = false;
              }
            else
              {
                value = null;
                changed = false;
              };

          updatedDependencies = replaceList "dependencies";
          updatedBuildInputs = replaceList "buildInputs";
          updatedPropagatedBuildInputs = replaceList "propagatedBuildInputs";
        in
        if
          updatedDependencies.changed || updatedBuildInputs.changed || updatedPropagatedBuildInputs.changed
        then
          dep.overridePythonAttrs (
            _:
            lib.filterAttrs (_: value: value != null) {
              dependencies = updatedDependencies.value;
              buildInputs = updatedBuildInputs.value;
              propagatedBuildInputs = updatedPropagatedBuildInputs.value;
            }
          )
        else
          dep
      else
        dep
    ) deps;

  # watchfiles' polling tests need inotify events that this sandbox does not
  # deliver; Omnigent only uses the library.
  watchfilesNoCheck = py.watchfiles.overridePythonAttrs (_: {
    doCheck = false;
  });

  watchfilesOnly = {
    watchfiles = watchfilesNoCheck;
  };

  # Their check suites pull watchfiles/fastapi-cli, which fail in the sandbox;
  # Omnigent's VM test covers the integration instead.
  noCheck =
    pkg:
    pkg.overridePythonAttrs (
      old:
      {
        doCheck = false;
        dontCheckRuntimeDeps = true;
      }
      // lib.filterAttrs (_: value: value != null) {
        dependencies =
          if old ? dependencies && lib.isList old.dependencies then
            replaceDeps dependencyReplacements old.dependencies
          else
            null;
        buildInputs =
          if old ? buildInputs && lib.isList old.buildInputs then
            replaceDeps dependencyReplacements old.buildInputs
          else
            null;
        propagatedBuildInputs =
          if old ? propagatedBuildInputs && lib.isList old.propagatedBuildInputs then
            replaceDeps dependencyReplacements old.propagatedBuildInputs
          else
            null;
      }
    );

  fastapiNoCheck = noCheck py.fastapi;
  fastapiCliNoCheck = noCheck py.fastapi-cli;
  sseStarletteNoCheck = noCheck py.sse-starlette;
  mcpNoCheck = noCheck py.mcp;
  claudeAgentSdkNoCheck = noCheck py.claude-agent-sdk;
  openaiAgentsNoCheck = noCheck py.openai-agents;

  githubCopilotSdk = py.buildPythonPackage rec {
    pname = "github-copilot-sdk";
    version = "1.0.35";
    format = "wheel";
    src = wheel "https://files.pythonhosted.org/packages/d6/1a/9da1f7dcf98bdbe842ce947e91aa16b597081b000d4c97be47073ba5d2a8/github_copilot_sdk-${version}-py3-none-any.whl" "sha256-oT8veR6FMeKY1+Kz4E0CMqELRcnNQDa82Dw9af2U8po=";
    dependencies = with py; [
      python-dateutil
      pydantic
      httpx
    ];
    # The SDK resolves COPILOT_CLI_PATH first; without it, it downloads the
    # pinned Copilot runtime into the mutable user cache at first launch.
    doCheck = false;
    pythonImportsCheck = [ "copilot" ];
    meta = {
      description = "Python SDK for driving the GitHub Copilot CLI";
      homepage = "https://github.com/microsoft/copilot-sdk";
      license = lib.licenses.mit;
      platforms = lib.platforms.linux;
    };
  };

  dependencyReplacements = {
    watchfiles = watchfilesNoCheck;
    fastapi = fastapiNoCheck;
    "fastapi-cli" = fastapiCliNoCheck;
    "sse-starlette" = sseStarletteNoCheck;
    mcp = mcpNoCheck;
    "claude-agent-sdk" = claudeAgentSdkNoCheck;
    "openai-agents" = openaiAgentsNoCheck;
  };

  omnigentClient = py.buildPythonPackage {
    pname = "omnigent-client";
    version = "0.27.0";
    format = "wheel";
    src = wheel "https://files.pythonhosted.org/packages/89/24/d94facb6919ed23357df6e46581cee2d1c6b9de49a2e23180cfad7955821/omnigent_client-0.27.0-py3-none-any.whl" "sha256-kXcuoGgbuok1i7/5utb3Xc4yKSueIwHpbkJK6KorRWw=";
    # The published client SDK pins omnigent==0.27.0, which would make the
    # build cyclic. Omnigent itself provides the runtime modules the SDK
    # imports, so build the SDK without that dependency here.
    dependencies = with py; [
      httpx
      pydantic
    ];
    dontCheckRuntimeDeps = true;
    doCheck = false;
    pythonImportsCheck = [ ];
    meta = {
      description = "Python client SDK for Omnigent server API";
      homepage = "https://github.com/omnigent-ai/omnigent";
      license = lib.licenses.asl20;
      platforms = lib.platforms.linux;
    };
  };

  omnigentUiSdk = py.buildPythonPackage {
    pname = "omnigent-ui-sdk";
    version = "0.27.0";
    format = "wheel";
    src = wheel "https://files.pythonhosted.org/packages/f7/f5/1a2aeaeb37262de2d85b4e864deafd4ec184037a6f24d3952c0f07a82652/omnigent_ui_sdk-0.27.0-py3-none-any.whl" "sha256-YQLO3v374jjFs6vjEbTzYZnhzdZUNwLXwM9f/xqaJPw=";
    dependencies = with py; [
      omnigentClient
      prompt-toolkit
      pyyaml
      rich
    ];
    doCheck = false;
    pythonImportsCheck = [ ];
    meta = {
      description = "Terminal UI components for Omnigent clients";
      homepage = "https://github.com/omnigent-ai/omnigent";
      license = lib.licenses.asl20;
      platforms = lib.platforms.linux;
    };
  };

  # Not in nixpkgs; use the abi3 manylinux wheel, which carries the Rust
  # extension and is ABI-stable across CPython 3.10+.
  frizbee = py.buildPythonPackage {
    pname = "frizbee";
    version = "0.13.0";
    format = "wheel";
    src =
      if pkgs.stdenv.hostPlatform.system == "aarch64-linux" then
        wheel "https://files.pythonhosted.org/packages/18/3e/866f78cdb95b3ea379f07c8e5dad2771a78ad649d5a6f0b2ae0f1f7a8438/frizbee-0.13.0-cp310-abi3-manylinux_2_17_aarch64.manylinux2014_aarch64.whl" "sha256-QDJD51aQrskLNxFrsuQnDCQTVc5KTvEwP1kngN9CI1Y="
      else
        wheel "https://files.pythonhosted.org/packages/45/e1/5d2345348ecdb8b8eddfa0ddac79370e349b6c5ecb658e58938dc01e9113/frizbee-0.13.0-cp310-abi3-manylinux_2_17_x86_64.manylinux2014_x86_64.whl" "sha256-Ez4ynvpXkSQ0xN4Pk1FY6mm2wCohV9XXcrP4u0XOrXY=";
    doCheck = false;
    pythonImportsCheck = [ "frizbee" ];
    meta = {
      description = "Fuzzy file path ranking library";
      homepage = "https://github.com/omnigent-ai/frizbee";
      license = lib.licenses.asl20;
      platforms = [
        "x86_64-linux"
        "aarch64-linux"
      ];
    };
  };
in
py.buildPythonPackage {
  pname = "omnigent";
  version = "0.27.0";
  format = "wheel";
  src = wheel "https://files.pythonhosted.org/packages/7e/51/41f3b2d7b48008c8d6e95c4e1197a28471bf1cf41d6d314960a133a09e14/omnigent-0.27.0-py3-none-any.whl" "sha256-wYCE5RUBmV6y6s/Ln+M1eMDVrIXWUEbWfbW1278htZ4=";

  # mcp 2.x renamed streamablehttp_client to streamable_http_client and
  # McpError to MCPError. Omnigent 0.27.0 still uses the old names in its
  # tool MCP client.
  postInstall = ''
    mcpFile="$(find "$out" -path '*omnigent/tools/mcp.py' -print -quit)";
    substituteInPlace "$mcpFile" \
      --replace 'streamablehttp_client' 'streamable_http_client' \
      --replace 'McpError' 'MCPError'

    # Codex configs managed by Nix are read-only store symlinks. Omnigent
    # copies config.toml into private CODEX_HOME directories but keeps the
    # source mode, so writing trust/model/MCP updates fails with EACCES.
    codexExecutor="$(find "$out" -path '*omnigent/inner/codex_executor.py' -print -quit)"
    substituteInPlace "$codexExecutor" \
      --replace-fail \
        '    if required_brokered_probe is not None:' \
        '    target_config = target_dir / "config.toml"
        if target_config.is_symlink():
            target_config.unlink()
        elif target_config.is_file():
            os.chmod(target_config, 0o600)
        if required_brokered_probe is not None:' \
      --replace-fail \
        '            dest_path.write_text(tomlkit.dumps(minimal_document))' \
        '            dest_path.write_text(tomlkit.dumps(minimal_document))
                os.chmod(dest_path, 0o600)' \
      --replace-fail \
        '        shutil.copy2(source_file, dest_path)' \
        '        shutil.copy2(source_file, dest_path)
            os.chmod(dest_path, 0o600)'

    codexAppServer="$(find "$out" -path '*omnigent/harnesses/codex_native/app_server.py' -print -quit)"
    substituteInPlace "$codexAppServer" \
      --replace-fail \
        '    if not config_path.is_symlink():
            return
        target = config_path.resolve()
        config_path.unlink()
        if target.is_file():
            import shutil

            shutil.copy2(target, config_path)' \
        '    if config_path.is_symlink():
            target = config_path.resolve()
            config_path.unlink()
            if target.is_file():
                import shutil

                shutil.copy2(target, config_path)
        if config_path.is_file():
            os.chmod(config_path, 0o600)'

    # Seed the SDK Copilot picker row. Upstream documents Copilot as a custom
    # agent (https://github.com/omnigent-ai/omnigent/issues/18751); the harness
    # reads the host's provider config, so the bundled spec only names "copilot".
    # The wheel is unpacked into site-packages, so use the same target dir as
    # the model-options patch below.
    patch -p1 -d "$out/${pkgs.python312.sitePackages}" < ${./patches/copilot-picker-agent.patch}

    # Upstream issue https://github.com/omnigent-ai/omnigent/issues/16042
    # requests Copilot models in the launch picker; PR
    # https://github.com/omnigent-ai/omnigent/pull/16043 implements it with
    # the Copilot SDK. This 0.27.0 wheel does not use that SDK for
    # provider-backed Copilot, so list the configured gateway models via its
    # /v1/models catalog.
    patch -p1 -d "$out/${pkgs.python312.sitePackages}" < ${./patches/copilot-model-options.patch}

  '';

  postFixup = ''
    # The launcher adds the package environment via site.addsitedir. Child
    # processes call sys.executable with -I, which ignores PYTHONPATH, and
    # runner-spawned agents do not inherit it. Provide a Python wrapper that
    # restores the site-packages and maps -I to -P so cwd stays off sys.path
    # while the explicit PYTHONPATH still applies.
    pythonPath="$(grep -o "/nix/store/[^']*/lib/python3.12/site-packages" "$out/bin/.omnigent-wrapped" | sort -u | paste -sd: -)"
    mkdir -p "$out/lib/omnigent-python"
    cat > "$out/bin/omnigent-python" <<'EOF'
    #!@shell@
    export PYTHONNOUSERSITE='true'
    export PYTHONPATH='@pythonPath@'
    args=()
    for arg in "$@"; do
      case "$arg" in
        -I) args+=(-P) ;;
        *) args+=("$arg") ;;
      esac
    done
    exec '@python@' "''${args[@]}"
    EOF
    chmod +x "$out/bin/omnigent-python"
    cat > "$out/lib/omnigent-python/sitecustomize.py" <<'EOF'
    import sys
    sys.executable = '@pythonWrapper@'
    EOF
    substituteInPlace "$out/bin/omnigent-python" \
      --replace-fail '@shell@' '${pkgs.runtimeShell}' \
      --replace-fail '@pythonPath@' "$out/lib/omnigent-python:$pythonPath" \
      --replace-fail '@python@' '${pkgs.python312}/bin/python3.12'
    substituteInPlace "$out/lib/omnigent-python/sitecustomize.py" \
      --replace-fail '@pythonWrapper@' "$out/bin/omnigent-python"
    for wrapper in "$out/bin/omnigent" "$out/bin/omni"; do
      substituteInPlace "$wrapper" \
      --replace-fail 'exec -a "$0"' "export PYTHONPATH='$out/lib/omnigent-python:$pythonPath'
    exec -a \"\$0\""
    done
  '';

  dependencies = replaceDeps dependencyReplacements (
    with py;
    [
      omnigentClient
      omnigentUiSdk
      pyyaml
      json5
      openai
      rich
      cryptography
      idna
      prompt-toolkit
      mcp
      jsonschema
      starlette
      uvicorn
      websockets
      httpx
      ftfy
      psutil
      frizbee
      cel-python
      keyring
      pillow
      tomlkit
      alembic
      anyio
      cachetools
      filelock
      click
      fastapi
      pexpect
      pyte
      pydantic
      sqlalchemy
      zstandard
      tiktoken
      opentelemetry-api
      claude-agent-sdk
      githubCopilotSdk
      openai-agents
      pyjwt
      argon2-cffi
      packaging
      certifi
      protobuf
      python-dateutil
    ]
  );

  doCheck = false;
  dontCheckRuntimeDeps = true;
  pythonImportsCheck = [ "omnigent.cli" ];
  mainProgram = "omnigent";

  meta = {
    description = "Declarative agent authoring and runtime framework";
    homepage = "https://github.com/omnigent-ai/omnigent";
    license = lib.licenses.asl20;
    mainProgram = "omnigent";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
