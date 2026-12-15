# From https://github.com/NixOS/nixpkgs/issues/148048
{ pkgs, nix-update-script, ... }:
pkgs.stdenv.mkDerivation rec {
  pname   = "infer";
  version = "1.3.0";

  src = pkgs.fetchzip {
    url = "https://github.com/facebook/infer/releases/download/v${version}/infer-linux-x86_64-v${version}.tar.xz";
    hash = "sha256-mp2Ezfj81awdyPJ70CndrOVWejcqF/pTSSpktss7b8o=";
  };

  buildInputs = with pkgs; [
    ncurses
    libxml2
    zlib
    # From 1.2.0
    zstd
    # Provides libstdc++.so.6, libgcc_s.so.1 and libffi.so.8 for infer binaries
    stdenv.cc.cc
    libffi
  ];
  nativeBuildInputs = [ pkgs.autoPatchelfHook ];
  passthru.updateScript = nix-update-script { };

  installPhase = ''
    # This depends libclang and libpython: there are huge.
    # But this is unnecessary for java.
    rm -r ./lib/infer/facebook-clang-plugins

    mkdir -p $out/{bin,lib}

    cp -r ./bin $out
    cp -r ./lib $out
  '';
}

