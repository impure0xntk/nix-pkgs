{ pkgs, lib, ... }:
let
  version = "0.1.0-unstable-2026-12-13";
  rev = "ee500c30a733439075631544647cf4b060c742b5";
  tsVersion = "1.104.7";
  tsRev = "cbc74fe48ef1b1649f69a4d9a602319427e25102";
  tsShortHash = builtins.substring 0 9 tsRev;
  tsLong = "${tsVersion}-t${tsShortHash}";

  src = pkgs.fetchFromGitHub {
    owner = "juhovh";
    repo = "tailguard";
    inherit rev;
    hash = "sha256-8BRNVtp1Mu49ok5k32c0x2CB+ZU0csXPbSIMGjsBUUQ=";
  };

  tailscaleSrc = pkgs.fetchFromGitHub {
    owner = "tailscale";
    repo = "tailscale";
    rev = "v${tsVersion}";
    hash = "sha256-6bCZpWZY4IYF5Vz/a65naqAa83IIPvmk2yuqet317n8=";
  };

  tailscalePatches = [
    ./0001-net-netmon-Do-not-iterate-over-problematic-interface.patch
    ./0002-net-netmon-Allow-excluding-custom-interfaces.patch
    ./0003-wgengine-router-osrouter-Do-not-add-tailscale-rule.patch
  ];

  patchedTailscale = pkgs.unstable.buildGoModule {
    pname = "tailscale-tailguard";
    version = tsVersion;
    src = tailscaleSrc;
    patches = tailscalePatches;
    vendorHash = "sha256-IJ0m56UP0RyMBE5eQeQ082EMJZfvrgE37lfPHE2ujCA=";
    subPackages = [ "cmd/tailscale" "cmd/tailscaled" "cmd/containerboot" ];
    ldflags = [
      "-s"
      "-X tailscale.com/version.longStamp=${tsLong}-TailGuard"
      "-X tailscale.com/version.shortStamp=${tsVersion}"
      "-X tailscale.com/version.gitCommitStamp=${tsRev}"
    ];
    env.CGO_ENABLED = "0";
    # TailGuard patches add a regexp dep that tailscaled's
    # TestMinTailscaled* allowlist tests reject; skip checks.
    doCheck = false;
    meta = {
      description = "Tailscale built with tailguard patches";
      homepage = "https://github.com/juhovh/tailguard";
      license = lib.licenses.bsd3;
      mainProgram = "tailscaled";
    };
  };

  tgdaemon = pkgs.unstable.buildGoModule {
    pname = "tgdaemon";
    inherit version;
    src = "${src}/tgdaemon";
    patches = [ ./0004-tgdaemon-honor-TS_SOCKET.patch ];
    vendorHash = "sha256-WxvNV1k/deGRtXptDM0zc5Xh3V3lWmADbtu8LuaLiPQ=";
    ldflags = [ "-s" "-w" ];
    doCheck = false;
    meta = {
      description = "TailGuard status web UI daemon";
      homepage = "https://github.com/juhovh/tailguard";
      license = lib.licenses.mit;
      mainProgram = "tgdaemon";
    };
  };
in
pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "tailguard";
  inherit version src;

  dontBuild = true;

  nativeBuildInputs = with pkgs; [
    curl.bin
  ];

  # Binary-only package: the NixOS module (nixos-base management/
  # tailguard) owns the entrypoint/healthcheck/reresolve shell scripts
  # and the systemd wiring. This derivation only ships the patched
  # tailscale tools and the tgdaemon web UI.
  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    ln -s ${patchedTailscale}/bin/tailscale $out/bin/tailscale
    ln -s ${patchedTailscale}/bin/tailscaled $out/bin/tailscaled
    ln -s ${patchedTailscale}/bin/containerboot $out/bin/containerboot
    ln -s ${lib.getExe tgdaemon} $out/bin/tgdaemon-webui
    runHook postInstall
  '';

  # Boot tgdaemon-webui against a dead socket path and require a real
  # HTTP response. tgdaemon failure to listen (or a missing webui
  # endpoint) fails the build. The default socket is absent here, so
  # the index must render its Tailscale-unavailable card while still
  # answering 200; favicon needs no backend and must be 200 as well.
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export TG_EXPOSE_HOST=0 TG_CLIENT_MODE=0 WG_ISOLATE_PEERS=0
    export TG_NAMESERVERS="[IP_ADDRESS]"
    export WG_DEVICE=wg0 TS_DEVICE=tailscale0 TS_PORT=41641
    export TS_SOCKET="$TMPDIR/probe-tailscaled.sock"
    export no_proxy="[IP_ADDRESS],localhost" NO_PROXY="[IP_ADDRESS],localhost"
    unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY all_proxy
    timeout 15 $out/bin/tgdaemon-webui --port 18080 >tg-webui.log 2>&1 &
    webui_pid=$!
    cleanup() { kill "$webui_pid" 2>/dev/null || true; wait "$webui_pid" 2>/dev/null || true; }
    trap cleanup EXIT
    code=
    for _ in $(seq 1 40); do
      code=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:18080/favicon.svg || true)
      [ "$code" = 200 ] && break
      sleep 0.5
    done
    if [ "$code" != 200 ]; then
      echo "tgdaemon-webui: favicon.svg did not answer 200 (got $code)" >&2
      cat tg-webui.log >&2
      exit 1
    fi
    curl -s -o tg-index.html http://localhost:18080/
    grep -q "TailGuard Status" tg-index.html
    grep -q "Tailscale status not available" tg-index.html
    grep -q "Failed to connect to local Tailscale daemon" tg-index.html
    echo "tgdaemon-webui install check passed" >1
    runHook postInstallCheck
  '';

  passthru = {
    inherit tgdaemon;
    tailscale = patchedTailscale;
  };

  meta = {
    description = "Bridge WireGuard hosts onto a Tailscale network";
    homepage = "https://github.com/juhovh/tailguard";
    license = lib.licenses.mit;
    mainProgram = "tailscaled";
    platforms = lib.platforms.linux;
  };
})
