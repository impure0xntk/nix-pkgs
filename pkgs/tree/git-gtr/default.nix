{
  pkgs,
  lib,
  nix-update-script,
  ...
}:
pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "git-gtr";
  version = "3.3.1";

  src = pkgs.fetchFromGitHub {
    owner = "coderabbitai";
    repo = "git-worktree-runner";
    rev = "v${finalAttrs.version}";
    hash = "sha256-mMMAVPCfWfaIMIwd/DbSDGshITnuirlFz4DxE6wEM9k=";
  };

  passthru.updateScript = nix-update-script { };

  nativeBuildInputs = with pkgs; [ makeWrapper ];

  dontBuild = true;

  installPhase = ''
    mkdir -p $out/{bin,share/git-gtr}

    cp -r bin lib adapters completions templates $out/share/git-gtr/

    makeWrapper $out/share/git-gtr/bin/git-gtr $out/bin/git-gtr \
      --prefix PATH : ${
        lib.makeBinPath (
          with pkgs;
          [
            git
            coreutils
            gnused
            gnugrep
            findutils
            gawk
            perl # provides shasum used by lib/hooks.sh and lib/commands/init.sh
          ]
        )
      }
  '';

  meta = {
    description = "A portable, cross-platform CLI for managing git worktrees with ease";
    homepage = "https://github.com/coderabbitai/git-worktree-runner";
    license = lib.licenses.asl20;
    mainProgram = "git-gtr";
  };
})
