# LiteLLM custom guardrail that detects and masks secrets in proxy traffic.
#
# Upstream package.nix builds the wheel from the repo root, so it is reused via
# callPackage against the fetched source instead of duplicating the derivation.
# betterleaks (gitleaks' maintained successor) does the scanning; its v1.x config
# dialect is gitleaks TOML, so no scanner-side config work is needed here.
{
  pkgs,
  lib,
  ...
}:
let
  src = pkgs.fetchFromGitHub {
    owner = "impure0xntk";
    repo = "LiteLLM-Guardrail-Secret-Mask";
    rev = "605a881af1945a2f720976ae51ad6c02b9dda130"; # main @ 2026-12-06
    hash = "sha256-tsu/6ZMXF9ZkxJmjoouNMUjHIwEQ3J4S2iNr7nktl3o=";
  };
  # Matches the interpreter the litellm unit runs (pkgs.unstable.python3): the
  # guardrail resolved through PYTHONPATH has to be importable by that
  # interpreter, and building against another python set would pull a second
  # litellm into the closure.
  pythonPackages = pkgs.unstable.python3Packages;
  bundledData = "config/betterleaks.toml";
in
(pythonPackages.callPackage "${src}/nix/package.nix" {
  litellm = pythonPackages.litellm;
}).overrideAttrs (old: {
  # Installed copy of the bundled betterleaks ruleset. The NixOS module extends
  # it from custom configs, and neither it nor this package can rely on knowing
  # the python sitePackages path, so publish a stable location instead.
  postInstall = (old.postInstall or "") + ''
    mkdir -p $out/share/litellm-guardrail-secret-mask
    cp ${src}/${bundledData} $out/share/litellm-guardrail-secret-mask/betterleaks.toml
  '';
})
