# LiteLLM custom guardrail that fails stranded tool_calls responses so the
# Router counts the deployment as failed and retries/falls back.
#
# Upstream names the distribution after its callback package, while this
# package follows the repository name used by the secret-mask sibling. The
# guardrail still imports as `callbacks.stranded_tool_calls`, which is the
# path LiteLLM resolves through PYTHONPATH.
{
  pkgs,
  lib,
  ...
}:
let
  src = pkgs.fetchFromGitHub {
    owner = "impure0xntk";
    repo = "LiteLLM-Guardrail-Stranded-ToolCall";
    rev = "fc8241e4f6b176747ad50ac00ea7980d9962d8c706928141b751fdaba075968a"; # main @ 2026-12-18
    hash = "sha256-iq98cjp+Uh+bwUxlwHrjPf3F3q3ObQHmmafJ+f/x6Ww=";
  };
  # Matches the interpreter the litellm unit runs (pkgs.unstable.python3): the
  # guardrail resolved through PYTHONPATH has to be importable by that
  # interpreter, and building against another python set would pull a second
  # litellm into the closure.
  pythonPackages = pkgs.unstable.python3Packages;
in
pythonPackages.buildPythonPackage rec {
  pname = "litellm-guardrail-stranded-tool-call";
  version = "0.1.0";
  inherit src;
  pyproject = true;

  build-system = with pythonPackages; [
    setuptools
    wheel
  ];

  dependencies = [ pythonPackages.litellm ];

  # Upstream pins the LiteLLM release it was verified against, but the proxy
  # runs pkgs.unstable.litellm. The CustomGuardrail deployment-hook API used
  # here is still present, so allow the newer interpreter-matched release.
  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail 'name = "litellm-callback-stranded-tool-calls"' 'name = "litellm-guardrail-stranded-tool-call"' \
      --replace-fail 'litellm>=1.108.0,<1.109.0' 'litellm>=1.108.0'
  '';

  doCheck = false;
  pythonImportsCheck = [ "callbacks.stranded_tool_calls" ];

  meta = with lib; {
    description = "LiteLLM guardrail to detect and fail stranded tool_calls responses";
    homepage = "https://github.com/impure0xntk/LiteLLM-Guardrail-Stranded-ToolCall";
    license = licenses.asl20;
    maintainers = [ ];
    platforms = platforms.linux;
  };
}
