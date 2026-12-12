{
  pkgs,
  lib,
  ...
}:
let
  rev = "18c0b1b8ce3ff75726d7832bc8e59b6d21543596";
in
pkgs.stdenvNoCC.mkDerivation {
  pname = "git-gtr";
  version = "2.0.0-${rev}";

  src = pkgs.fetchFromGitHub {
    owner = "coderabbitai";
    repo = "git-worktree-runner";
    inherit rev;
    hash = "sha256-u2UNjVFtOY2Lb8USOxoUqG1+C2Oe+qboeZRDEGhFj3E=";
  };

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
}
