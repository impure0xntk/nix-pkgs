# TODO: remove after bumped memos in nixpkgs
{ pkgs, lib, nix-update-script, ... }:

let
  version = "26.11.3";
  memos-web = pkgs.my.memos-web;
in
pkgs.buildGo127Module {
  pname = "memos";
  version = version;
  src = pkgs.fetchFromGitHub {
    owner = "usememos";
    repo = "memos";
    rev = version;
    hash = "sha256-HuBKWmXUPxYSDoqb/o8d2FJxv1JkuvWHG9/CEW3rw00=";
  };
  vendorHash = "sha256-YAB0wH4fDdHUIfhUdJ7A5becxLNYBwolOHi+uyWtPlE=";
  # release-version tests require `git` runtime not
  # available in build sandbox; skip them.
  doCheck = false;
  ldflags = [
    "-X github.com/usememos/memos/internal/version.Version=${version}"
  ];
  preBuild = ''
    rm -rf server/frontend/dist
    cp -r ${memos-web} server/frontend/dist
  '';
  passthru.updateScript = nix-update-script { };
  meta = with lib; {
    homepage = "https://usememos.com";
    description = "Lightweight, self-hosted memo hub";
    license = licenses.mit;
    maintainers = [ ];
    mainProgram = "memos";
  };
}
