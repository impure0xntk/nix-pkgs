{
  stdenv,
  lib,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  libcap,
  ...
}:

let
  version = "0.18.0";

  targets = {
    x86_64-linux = {
      cli = "x86_64-unknown-linux-gnu";
      runtime = "linux-x64-gnu";
    };
    aarch64-linux = {
      cli = "aarch64-unknown-linux-gnu";
      runtime = "linux-arm64-gnu";
    };
  };

  target =
    targets.${stdenv.hostPlatform.system}
      or (throw "boxlite: unsupported system ${stdenv.hostPlatform.system}");

  cliSrc = fetchurl {
    url = "https://github.com/boxlite-ai/boxlite/releases/download/v${version}/boxlite-cli-v${version}-${target.cli}.tar.gz";
    hash =
      if stdenv.hostPlatform.system == "x86_64-linux" then
        "sha256-pauhcH6YcWlBCpVaTkkSXY2PURj1j+ljZsKUHMcS8TA="
      else
        "sha256-JM6Nx/oAa5m7msFEEuEBIkzgsELhC7ouShXUV1BdQiA=";
  };

  runtimeSrc = fetchurl {
    url = "https://github.com/boxlite-ai/boxlite/releases/download/v${version}/boxlite-runtime-v${version}-${target.runtime}.tar.gz";
    hash =
      if stdenv.hostPlatform.system == "x86_64-linux" then
        "sha256-2uwBJ1th/+RPY2YZNEinRS92tvEjYBn47mt90hBwSg0="
      else
        "sha256-W5lr+/mxD4m/uwTPxVGfW9LQ5KXTT8pbfhyALOXqaOc=";
  };
in

stdenv.mkDerivation {
  pname = "boxlite";
  inherit version;

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    stdenv.cc.cc.lib
    libcap
  ];

  unpackPhase = ''
    runHook preUnpack
    mkdir cli runtime
    tar -xzf ${cliSrc} -C cli
    tar -xzf ${runtimeSrc} -C runtime
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    install -Dm755 cli/boxlite $out/libexec/boxlite/boxlite
    mkdir -p $out/libexec/boxlite/runtime
    for file in runtime/boxlite-runtime/*; do
      install -m755 "$file" "$out/libexec/boxlite/runtime/"
    done

    # The upstream binary embeds and extracts a dynamically linked runtime into
    # $HOME. Point it at the patched runtime in the Nix store instead, and opt
    # out of usage reporting unless the caller overrides it.
    makeWrapper $out/libexec/boxlite/boxlite $out/bin/boxlite \
      --set-default BOXLITE_RUNTIME_DIR "$out/libexec/boxlite/runtime" \
      --set-default BOXLITE_TELEMETRY off

    runHook postInstall
  '';

  meta = {
    description = "Lightweight microVM sandbox runtime for AI agents";
    homepage = "https://github.com/boxlite-ai/boxlite";
    license = lib.licenses.asl20;
    mainProgram = "boxlite";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
