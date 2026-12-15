# Must be override cacheLocation attr. recommend to set the directory per user, like XDG_CACHE_DIR/textlint.";
# /tmp/textlint does not work.
{ pkgs, lib, nodejs, cacheLocation ? "/tmp/textlint", ... }:

let
  postPatchCommon = ''
    substituteInPlace package.json \
      --replace-quiet "git config --local core.hooksPath .githooks" ""
  '';

  genRuleNpmPackage = args@{ pname, version, src, postPatch ? postPatchCommon, ...}: pkgs.buildNpmPackage ({
    inherit pname version src nodejs postPatch;

    npmDeps = pkgs.importNpmLock {
      npmRoot = src;
    };
    npmConfigHook = pkgs.importNpmLock.npmConfigHook;

    nativeBuildInputs = [pkgs.nodejs];
  } // args);

  # https://github.com/NixOS/nixpkgs/blob/nixos-24.11/pkgs/by-name/te/textlint-rule-prh/package.nix
  genRuleYarnPackage = args@{ pname, version, src, postPatch ? postPatchCommon, yarnLock ? "${src}/yarn.lock", depsHash, ...}: pkgs.stdenvNoCC.mkDerivation  ({
    inherit pname version src postPatch;
    offlineCache = pkgs.fetchYarnDeps {
      yarnLock = yarnLock;
      hash = depsHash;
    };
    nativeBuildInputs = with pkgs; [
      nodejs
      yarnBuildHook
      yarnConfigHook
      yarnInstallHook
    ];
  } // builtins.removeAttrs args ["yarnLock" "depsHash"]);
  genRuleYarnPackageNoBuild = args@{ pname, version, src, postPatch ? postPatchCommon, yarnLock ? "${src}/yarn.lock", depsHash, ...}: pkgs.stdenvNoCC.mkDerivation ({
    inherit pname version src postPatch;
    offlineCache = pkgs.fetchYarnDeps {
      yarnLock = yarnLock;
      hash = depsHash;
    };
    nativeBuildInputs = with pkgs; [
      nodejs
      yarnConfigHook
      yarnInstallHook
    ];
  } // builtins.removeAttrs args ["yarnLock" "depsHash"]);

  genRuleArgs = args@{pname, version,
    owner,
    repo ? pname,
    rev ? version,
    sha256, ...}: {
    inherit pname version;
    src = pkgs.fetchFromGitHub {
      inherit repo owner sha256 rev;
    };
  } // builtins.removeAttrs args ["repo" "owner" "rev" "sha256"];
in
  pkgs.textlint.withPackages (with pkgs; [
    # General
    textlint-rule-prh
    (genRuleYarnPackage (genRuleArgs rec {
      pname = "textlint-filter-rule-allowlist";
      version = "4.0.0-${rev}";
      rev = "6745aaf904082f9539a6006c61c15acdceb79374";
      owner = "textlint";
      sha256 = "sha256-O5Hwg4uGKXDTCbkBn6k+0+JVsmLQ3Ch0rs9J5MlrXM0=";
      depsHash = "sha256-S1Ta8l0FtHx0mvHlWZtZ2fjJNwR9g5OQrH5vGlKzLUM=";
    }))
    (genRuleNpmPackage (genRuleArgs rec {
      pname = "textlint-rule-use-si-units";
      version = "2.0.0-${rev}";
      owner = "kn1cht";
      rev = "a77ba1bc802023cff44edca949fa6d722d314db8";
      sha256 = "sha256-1k4D1rV2uwj19kPsnj3j+CIX1UabheNge0uDQKbq2fk=";
    }))
    (genRuleYarnPackage (genRuleArgs rec {
      pname = "textlint-rule-date-weekday-mismatch";
      version = "1.1.1";
      rev = "v${version}";
      owner = "textlint-rule";
      sha256 = "sha256-KxhxJNO1QaKYY21K0/coipKYQAKWSX1kn0+yAuzRxtw=";
      depsHash = "sha256-yGL4FSUwjOnd9oZ47rh699vadHC5pmv9wDmNtwWbIRU=";
    }))
    (genRuleNpmPackage (genRuleArgs rec {
      # This is also included by rule-preset-japanese.
      pname = "textlint-rule-no-invalid-control-character";
      version = "3.0.0";
      rev = "v${version}";
      owner = "textlint-rule";
      sha256 = "sha256-jTNootemRXec/jKFsToOdXdMPXAgGzl8VKpISEAXErU=";
    }))
    (pkgs.stdenvNoCC.mkDerivation (genRuleArgs rec {
      # This is also included by rule-preset-japanese.
      pname = "textlint-rule-no-zero-width-spaces";
      version = "1.0.2-${rev}";
      rev = "02df83e90c4139e08b833c49651227fe40edebcc";
      owner = "textlint-rule";
      sha256 = "sha256-FopiR0N5U8xVOA9j88/JDh9vBcDVuDUOsB8mVPfCo2Q=";
      # 1.0.2 ships pnpm-lock.yaml instead of yarn.lock
      pnpmDeps = pkgs.fetchPnpmDeps {
        inherit pname version;
        src = pkgs.fetchFromGitHub {
          inherit owner rev sha256;
          repo = pname;
        };
        hash = "sha256-tgzM/QiOIdKkEHNHrexMF4izaUlmD3XxBxJ8DGEIxKw=";
        fetcherVersion = 5;
      };
      nativeBuildInputs = with pkgs; [ nodejs pnpm pnpmConfigHook ];
      configurePhase = ''
        runHook preConfigure
        ${pkgs.jq}/bin/jq 'del(.packageManager)' package.json > package.json.tmp
        mv package.json{.tmp,}
        runHook postConfigure
      '';
      buildPhase = ''
        runHook preBuild
        pnpm build || true
        runHook postBuild
      '';
      installPhase = ''
        runHook preInstall
        mkdir -p $out/lib/node_modules/${pname}
        cp -r . $out/lib/node_modules/${pname}
        runHook postInstall
      '';
    }))
    (genRuleNpmPackage (genRuleArgs rec {
      pname = "textlint-rule-doubled-spaces";
      version = "1.0.3";
      rev = "v${version}";
      owner = "iwamatsu0430";
      sha256 = "sha256-0SdqUpEdIaofW+0VQyC7AUMnH+YgDOmZjqW0Wos3tXk=";
    }))
    (genRuleNpmPackage (genRuleArgs {
      pname = "textlint-rule-no-curly-quotes";
      version = "1.0.0";
      owner = "aborazmeh";
      rev = "9d16590cc39c1e2ab8305e2eb9d47b95c0ade2e6";
      sha256 = "sha256-xKFDRe13J8do+3ThmkKc/quSvjomc6mUlKvW+RITtJU=";
    }))
    (genRuleYarnPackage (genRuleArgs rec {
      pname = "textlint-rule-no-unmatched-pair";
      version = "2.0.4";
      owner = "textlint-rule";
      rev = "v${version}";
      sha256 = "sha256-UDlKnjxFEQBnQ9hI9x6KsvbyJ7Fsr0c5+OrO/Aema7M=";
      depsHash = "sha256-mTU+wCXBIC+UVFkKgKeOFqijALzgwHy3TsbQYxfMOG8=";
    }))

    # Markdown
    textlint-rule-period-in-list-item
    (genRuleNpmPackage (genRuleArgs rec {
      pname = "textlint-filter-rule-comments";
      version = "1.3.0-${rev}";
      owner = "textlint";
      rev = "d546d2c4749c4188755b83240d6bb12e8a6f6e0e";
      sha256 = "sha256-iTC2BeOctlzJcX8Cp1wFwNtrW5n2bglmVU5bwDjr6E4=";
    }))
    (genRuleNpmPackage (genRuleArgs {
      pname = "textlint-rule-no-bold-paragraph";
      version = "1.0.0";
      owner = "aborazmeh";
      rev = "7deea27837e8e508da267e87cb870075a5dd6521";
      sha256 = "sha256-z86Y8zVjPMZSgCMB6G37Tg6GhO3NBelHHa8g7QrSY4k=";
    }))

    # English
    textlint-rule-write-good
    textlint-rule-alex # insensitive words
    textlint-rule-max-comma # limit maximum comma count of sentence
    textlint-rule-stop-words # find filler words, buzzwords, and clichés
    textlint-rule-terminology
    textlint-rule-en-max-word-count
    textlint-rule-unexpanded-acronym
    textlint-rule-no-start-duplicated-conjunction
    (genRuleNpmPackage (genRuleArgs rec {
      pname = "textlint-rule-diacritics";
      version = "2.1.4-${rev}";
      owner = "sapegin";
      rev = "932862747711d5c18d0dddd56d4a25e595c2cadb";
      sha256 = "sha256-0WTfhiYEhbrf9DMCC7qxqqC7OP/Evvn32dSSIFYuFVA=";
      # @types/node is an optional peer dep; tsc fails on fs/node:module types
      # but still emits out/, so tolerate the type errors.
      buildPhase = ''
        runHook preBuild
        npm run build || true
        runHook postBuild
      '';
    }))
    (genRuleNpmPackage (genRuleArgs rec {
      pname = "textlint-rule-apostrophe";
      version = "3.0.0";
      owner = "sapegin";
      rev = "v${version}";
      sha256 = "sha256-+2i6nJrKDJtG4yNu4voJ5YPz6Q3h5Hq6BUehmrXo1GA=";
    }))
    (genRuleYarnPackage (genRuleArgs rec {
      pname = "textlint-rule-en-capitalization";
      version = "2.0.3-${rev}";
      owner = "azu";
      rev = "6a3649dadc68abf56174838ec20178610a173e73";
      sha256 = "sha256-FSxKRvmaZMn0WcVS9svnh22Wa02jYdR/5001j2PBH/A=";
      depsHash = "sha256-q7dGRFrgHAo1ikNvDzDjmuBagu8xoM01upvifJmAVgU=";
    }))
    (genRuleYarnPackage (genRuleArgs rec {
      pname = "textlint-rule-sentence-length";
      version = "5.2.1";
      owner = "textlint-rule";
      rev = "v${version}";
      sha256 = "sha256-pGmS6KBF2L7MQsONNNhtmsVwcKOV6Py/uR6pic7b8vo=";
      depsHash = "sha256-qhRjX++JmTGGHPzsTMG0iIF86B4ZmqgB2gtfvqI2BQc=";
    }))
    (genRuleYarnPackage (genRuleArgs rec {
      # For languagetool
      pname = "textlint-rule-gramma";
      version = "1.0.2-${rev}";
      rev = "08694987d276048ef59dea93256ff766582c1932";
      owner = "textlint-rule";
      sha256 = "sha256-TH5mghPIVHWetbpy0CCDOxiXDMytkxSFIJgmHZEoC4c=";
      depsHash = "sha256-mtig62RYVbtxVIZGGCAVIkD4KxIwpxrqRrupLbalf0E=";
    }))

    # Japanese
    textlint-rule-abbr-within-parentheses
    (genRuleYarnPackageNoBuild (genRuleArgs rec {
      pname = "textlint-rule-preset-japanese";
      version = "10.1.0-${rev}";
      owner = "textlint-ja";
      rev = "6c00da1bc1a1391977d3150faea0c76207121a92";
      sha256 = "sha256-siF0uhhAySXAQPjLbAbk977w0323x1SQOn02HCp/SEU=";
      depsHash = "sha256-e6h73CUgb0LreVs7leqkdixhxMB6uJfm6WRxbZgXUfI=";
    }))
    (genRuleNpmPackage (genRuleArgs rec {
      pname = "textlint-rule-preset-ja-technical-writing";
      version = "12.1.0-${rev}";
      owner = "textlint-ja";
      rev = "fe7b35c72189de9a6c0f67fddc6ce6e9ea7736ba";
      sha256 = "sha256-dTntShT47uek6iuyeCm0VWDTiPfUAq60QSGSOYXKFLc=";
      dontBuild = true;
    }))
    (pkgs.stdenvNoCC.mkDerivation (let
      pname = "textlint-rule-preset-ai-writing";
      version = "1.7.2";
      rev = "v${version}";
      owner = "textlint-ja";
      src = pkgs.fetchFromGitHub {
        inherit rev owner;
        repo = pname;
        sha256 = "sha256-5nVVvK8SorxeB9qm4dYl33meEAckQDfDjGcgbaM9ong=";
      };

      changeToPnpnProject = ''
        ${pkgs.jq}/bin/jq 'del(.packageManager)' \
          package.json > package.json.tmp
        mv package.json{.tmp,}
      ''; 
    in {
      inherit pname version src;

      # This project does not uses pnpm, but plain npm fails with "error: attribute 'resolved' missing".
      # This is caused by textlint has workspace and the package in workspace does not add "resolved" key.
      # Try to use pnpm instead.
      pnpmDeps = pkgs.fetchPnpmDeps {
        inherit pname version src;
        hash = "sha256-6yW71PdNcSZaqNV8BndN2NB3uHb4u95QrZt75nQShOk=";
        fetcherVersion = 5;
        preInstall = changeToPnpnProject;
      };

      nativeBuildInputs = with pkgs; [
        nodejs
        pnpm
        pnpmConfigHook
      ];

      configurePhase = ''
        runHook preConfigure

        ${changeToPnpnProject}

        runHook postConfigure
      '';
      buildPhase = ''
        # Failed with " error TS2307: Cannot find module '@textlint/ast-node-types' or its corresponding type declarations"
        # but create lib/ successfully.
        pnpm build || true
      '';

      installPhase = ''
        runHook preInstall

        mkdir -p $out/lib/node_modules/${pname}
        cp -r . $out/lib/node_modules/${pname}

        runHook postInstall
      '';
    }))

    (pkgs.stdenvNoCC.mkDerivation (genRuleArgs rec {
      pname = "textlint-rule-preset-jtf-style";
      version = "3.1.0";
      owner = "textlint-ja";
      rev = "v${version}";
      sha256 = "sha256-dMRSFfMrshrr9Fu/wlpQ7YedyBr0xHRrvc6odUeo0Ig=";
      # 3.1.0 ships pnpm-lock.yaml instead of yarn.lock
      pnpmDeps = pkgs.fetchPnpmDeps {
        inherit pname version;
        src = pkgs.fetchFromGitHub {
          inherit owner rev sha256;
          repo = pname;
        };
        hash = "sha256-zFAnCmwEdrw8Sz0vycI/5nkNOZ+dDw5q/lU2G1zpzZs=";
        fetcherVersion = 5;
      };
      nativeBuildInputs = with pkgs; [
        nodejs
        pnpm
        pnpmConfigHook
      ];
      configurePhase = ''
        runHook preConfigure
        ${pkgs.jq}/bin/jq 'del(.packageManager)' package.json > package.json.tmp
        mv package.json{.tmp,}
        runHook postConfigure
      '';
      buildPhase = ''
        runHook preBuild
        pnpm build || true
        runHook postBuild
      '';
      installPhase = ''
        runHook preInstall
        mkdir -p $out/lib/node_modules/${pname}
        cp -r . $out/lib/node_modules/${pname}
        runHook postInstall
      '';
    }))
    (genRuleYarnPackage (genRuleArgs rec {
      pname = "textlint-rule-no-synonyms";
      version = "1.3.0-${rev}";
      rev = "d7598faf7c4bd1484553aa590682dd416b96124c";
      owner = "textlint-ja";
      sha256 = "sha256-cAnvPmgRtHPGjHf577MBIfIOVLDo2R6pzN7SYy7YUm8=";
      depsHash = "sha256-IoWDjG1CNedi1X7CvQWUfuJtMFnaJYMUNzU/emY8VpY=";
    }))
    (pkgs.stdenvNoCC.mkDerivation (genRuleArgs {
      # peerDependencies of textlint-rule-no-synonyms; 20.x ships pnpm-lock.yaml and only devDependencies, so install files directly
      pname = "sudachi-synonyms-dictionary";
      version = "20.0.1";
      rev = "fdc5175e84e0fc145862e8b946b840d6f7b65fcb";
      owner = "azu";
      sha256 = "sha256-tWW/gQkEFSXNPFJ7ziR4mGBIjUu0XxbnEbpW0FUAG7w=";
      dontBuild = true;
      installPhase = ''
        runHook preInstall
        mkdir -p $out/lib/node_modules/${"sudachi-synonyms-dictionary"}
        cp -r . $out/lib/node_modules/${"sudachi-synonyms-dictionary"}
        runHook postInstall
      '';
    }))
    (genRuleYarnPackage (genRuleArgs rec {
      pname = "textlint-rule-no-mixed-zenkaku-and-hankaku-alphabet";
      version = "1.0.1-${rev}";
      rev = "4dee8bf94ea3fbfc1cbb18fd2e64822fcd17ec03";
      owner = "textlint-ja";
      sha256 = "sha256-1L2RXCQueJ0mv8my5Cgvs2i938tomz2fbaFth8qnWTY=";
      depsHash = "sha256-Zmkxqw7I7TJ1CEVicDakwusllDTSnmoKzKW1relqOa4=";
    }))
    (pkgs.stdenvNoCC.mkDerivation (genRuleArgs rec {
      pname = "textlint-rule-ja-no-abusage";
      version = "3.0.1-${rev}";
      rev = "57bb208a54abbe60a0f6e6ee423f84ce2ef58507";
      owner = "textlint-ja";
      sha256 = "sha256-YcyBKmQtmco1gEszY3jmR2Y34EI28CDpCs4/ppyzGug=";
      # 3.0.1 ships pnpm-lock.yaml instead of yarn.lock
      pnpmDeps = pkgs.fetchPnpmDeps {
        inherit pname version;
        src = pkgs.fetchFromGitHub {
          inherit owner rev sha256;
          repo = pname;
        };
        hash = "sha256-fEgLHcmL/776AwasYHpIfGMGoWWdBUrC4YuokxPq0HE=";
        fetcherVersion = 5;
      };
      nativeBuildInputs = with pkgs; [ nodejs pnpm pnpmConfigHook ];
      configurePhase = ''
        runHook preConfigure
        ${pkgs.jq}/bin/jq 'del(.packageManager)' package.json > package.json.tmp
        mv package.json{.tmp,}
        runHook postConfigure
      '';
      buildPhase = ''
        runHook preBuild
        pnpm build || true
        runHook postBuild
      '';
      installPhase = ''
        runHook preInstall
        mkdir -p $out/lib/node_modules/${pname}
        cp -r . $out/lib/node_modules/${pname}
        runHook postInstall
      '';
    }))
    (genRuleYarnPackage (genRuleArgs rec {
      pname = "textlint-rule-prefer-tari-tari";
      version = "1.0.3-${rev}";
      rev = "362bccfc191e59674fd940de749ecc7da9a33aae";
      owner = "textlint-ja";
      sha256 = "sha256-a5QMHfUYudh33L9ATgsdIHX+eKmwUk1iA8DrGB6yrX4=";
      depsHash = "sha256-54lvSyZ12FBRkBoGukHf6iXoKTn2T0NYdZXqITp+kcY=";
    }))
    (pkgs.stdenvNoCC.mkDerivation (genRuleArgs rec {
      pname = "textlint-rule-no-dropping-i";
      version = "3.0.1-${rev}";
      rev = "02dda2125219da75e9358dc64c20efd600d28954";
      owner = "textlint-ja";
      sha256 = "sha256-04SYxln4YtVsnxLwXgCiiQBzuUF0bO3pE0ubkayrwhY=";
      # ships pnpm-lock.yaml instead of yarn.lock
      pnpmDeps = pkgs.fetchPnpmDeps {
        inherit pname version;
        src = pkgs.fetchFromGitHub {
          inherit owner rev sha256;
          repo = pname;
        };
        hash = "sha256-a3g712tpuBfsTu8+DEYCD/SO+76Kux7//9ElAQc2DiY=";
        fetcherVersion = 5;
      };
      nativeBuildInputs = with pkgs; [ nodejs pnpm pnpmConfigHook ];
      configurePhase = ''
        runHook preConfigure
        ${pkgs.jq}/bin/jq 'del(.packageManager)' package.json > package.json.tmp
        mv package.json{.tmp,}
        runHook postConfigure
      '';
      buildPhase = ''
        runHook preBuild
        pnpm build || true
        runHook postBuild
      '';
      installPhase = ''
        runHook preInstall
        mkdir -p $out/lib/node_modules/${pname}
        cp -r . $out/lib/node_modules/${pname}
        runHook postInstall
      '';
    }))
    (pkgs.stdenvNoCC.mkDerivation (genRuleArgs rec {
      # Too slow: spent 900msec
      pname = "textlint-rule-no-insert-re";
      version = "1.0.3-${rev}";
      rev = "df5db3d6a6bc3739ca525410bb492d8a837647f7";
      owner = "textlint-ja";
      sha256 = "sha256-dtI8UCX4K0Ft0kfgr9QnaMtD3vHKXrNAsU2klBzGQ4o=";
      # ships pnpm-lock.yaml instead of yarn.lock
      pnpmDeps = pkgs.fetchPnpmDeps {
        inherit pname version;
        src = pkgs.fetchFromGitHub {
          inherit owner rev sha256;
          repo = pname;
        };
        hash = "sha256-a3g712tpuBfsTu8+DEYCD/SO+76Kux7//9ElAQc2DiY=";
        fetcherVersion = 5;
      };
      nativeBuildInputs = with pkgs; [ nodejs pnpm pnpmConfigHook ];
      configurePhase = ''
        runHook preConfigure
        ${pkgs.jq}/bin/jq 'del(.packageManager)' package.json > package.json.tmp
        mv package.json{.tmp,}
        runHook postConfigure
      '';
      buildPhase = ''
        runHook preBuild
        pnpm build || true
        runHook postBuild
      '';
      installPhase = ''
        runHook preInstall
        mkdir -p $out/lib/node_modules/${pname}
        cp -r . $out/lib/node_modules/${pname}
        runHook postInstall
      '';
      # textlint-rule-no-insert-re depends @textlint/ast-node-types
      postInstall = ''
        mkdir -p $out/lib/node_modules/@textlint-ja/${pname}/node_modules/@textlint/
        cp -r -L ${pkgs.textlint}/lib/node_modules/@textlint/ast-node-types \
          $out/lib/node_modules/@textlint-ja/${pname}/node_modules/@textlint/
      '';
    }))
    (genRuleYarnPackage (genRuleArgs {
      pname = "textlint-rule-abbr-within-parentheses";
      version = "1.0.2";
      owner = "azu";
      sha256 = "sha256-CBrf7WtvywDmtuSyxkDtAyjmrj7KS3TQLSsNfMxeWXw=";
      depsHash = "sha256-N4tnja6qTo7jtn7Dh4TwBUCUKfbIbHvdZ7aeJcE+NlU=";
    }))
    (genRuleNpmPackage (genRuleArgs rec {
      pname = "textlint-rule-ja-overlooked-typo";
      version = "0.0.1-${rev}";
      owner = "GunseiKPaseri";
      rev = "f8ed17feee93189483ea80c5e51928cb101434a4";
      sha256 = "sha256-63oCqqwGGNqGSQToyQDmb1j9ybSR9phn6fkRHQ+Pg5M=";
    }))

    # textlint-rule-preset-ja-spacing is too complicated: monorepo package.
    (let
      pname = "textlint-rule-preset-ja-spacing";
      version = "3.1.0-${rev}";
      rev = "bc6fb68d859eb16c5caa38c6d7f894dad0285978";
      repoRoot = pkgs.fetchFromGitHub {
        inherit rev;
        owner = "textlint-ja";
        repo = pname;
        sha256 = "sha256-FaEwGFM7UL5ZcMBLGltAyX8UItCWdu7kDZyrmr0WGPs=";
      };
    in pkgs.stdenvNoCC.mkDerivation {
      inherit pname version;
      src = repoRoot;

      # fetchYarnDeps downloads with fixed parallelism of 4 and no retry;
      # on this network the burst resets connections (ECONNRESET) and the
      # sandboxed builder then stalls registering the output. Fetch the
      # same lockfile entries sequentially instead.
      offlineCache = pkgs.stdenvNoCC.mkDerivation {
        name = "offline";
        dontUnpack = true;
        nativeBuildInputs = with pkgs; [ nodejs cacert prefetch-yarn-deps ];
        buildPhase = ''
          runHook preBuild
          mkdir -p $out
          cd $out
          cp ${repoRoot}/yarn.lock .
          node -e '
            const fs = require("fs");
            const crypto = require("crypto");
            const https = require("https");
            const { execFileSync } = require("child_process");
            const lockfile = require("${pkgs.prefetch-yarn-deps}/libexec/yarnpkg-lockfile.js");
            const urlToName = url => url.replace(/https:\/\/(.)*(.com)\//g, "").replace(/[@/%:-]/g, "_");
            const get = (url, redirects = 0) => new Promise((resolve, reject) => {
              https.get(url, res => {
                if (redirects > 10) return reject(new Error("too many redirects: " + url));
                if (res.statusCode === 301 || res.statusCode === 302) {
                  res.resume();
                  return resolve(get(new URL(res.headers.location, url).href, redirects + 1));
                }
                if (res.statusCode !== 200) { res.resume(); return reject(new Error("HTTP " + res.statusCode + " for " + url)); }
                const chunks = [];
                res.on("data", c => chunks.push(c));
                res.on("end", () => resolve(Buffer.concat(chunks)));
                res.on("error", reject);
              }).on("error", reject);
            });
            const sleep = ms => new Promise(r => setTimeout(r, ms));
            (async () => {
              const lockContents = fs.readFileSync("yarn.lock", "utf-8");
              const lockData = lockfile.parse(lockContents);
              const seen = new Map();
              for (const v of Object.values(lockData.object)) if (v.resolved) seen.set(v.resolved, v);
              let i = 0;
              for (const [resolved, v] of seen) {
                const [url, hash] = resolved.split("#");
                const fileName = urlToName(url);
                const crypto_type = v.integrity ? v.integrity.split("-")[0] : "sha1";
                const expected = v.integrity ? Buffer.from(v.integrity.split("-")[1], "base64").toString("hex") : hash;
                console.log("downloading " + url);
                let buf, lastErr;
                for (let attempt = 1; attempt <= 5; attempt++) {
                  try { buf = await get(url); lastErr = null; break; }
                  catch (e) { lastErr = e; console.log("retry " + attempt + " for " + url + ": " + e.message); await sleep(1000 * attempt); }
                }
                if (lastErr) throw lastErr;
                if (expected) {
                  const h = crypto.createHash(crypto_type).update(buf).digest("hex");
                  if (h !== expected) throw new Error("hash mismatch for " + url + ": expected " + expected + ", got " + h);
                }
                fs.writeFileSync(fileName, buf);
                i++;
              }
              console.log("Done " + i + " packages");
            })().catch(e => { console.error(e); process.exit(1); });
          '
          runHook postBuild
        '';
        outputHashMode = "recursive";
        outputHashAlgo = "sha256";
        outputHash = "sha256-9/pxt/TwX0LyZYBnivgJDAxVY5inZR1RPe752eeQmcs=";
      };

      nativeBuildInputs = (with pkgs; [nodejs yarn]) ++ (with pkgs; [
        yarnBuildHook
        yarnConfigHook
        # yarnInstallHook

        jq
      ]);

      # By default cannot load "textlint-rule-preset-ja-spacing" because the entrypoint is missing on project root.
      # Thus add "main" section to package.json
      # See postInstall.
      postPatch = postPatchCommon + ''
        # Replace "lerna run build" to "yarn workspaces run build" for monorepo management
        # because lerna fails on NixOS.
        jq '.scripts.build = "yarn workspaces run build" | . + {"name": "${pname}", "version": "${version}", "main": "lib/${pname}.js"}' \
          package.json > package.json.tmp
        mv package.json{.tmp,}

        # Remove unused and failed package
        rm -rf website
      '';

      # yarnInstallHook executes "yarn pack", and it includes the files except "yarn build" results.
      # (e.g. lib/index.js as entrypoint is NOT included.)
      #
      # Based on https://github.com/NixOS/nixpkgs/blob/f771eb401a46846c1aebd20552521b233dd7e18b/pkgs/by-name/te/textlint-rule-preset-ja-technical-writing/package.nix#L65
      installPhase = ''
        runHook preInstall

        yarn install --ignore-engines --ignore-platform --ignore-scripts --no-progress --non-interactive --offline \
          --frozen-lockfile --force --production=true

        mkdir -p $out/lib/node_modules/${pname}
        cp -r . $out/lib/node_modules/${pname}

        runHook postInstall
      '';

      # The entrypoint of "textlint-rule-preset-ja-spacing" is in "packages/textlint-rule-preset-ja-spacing".
      postInstall = ''
        # Create entrypoint
        mkdir -p $out/lib/node_modules/${pname}/lib
        cp $src/packages/${pname}/src/index.js $out/lib/node_modules/${pname}/lib/${pname}.js
      '';
    })
    (let
      proofdictCacheLocation = cacheLocation + "/proofdict";

      pname = "textlint-rule-proofdict";
      version = "3.1.2-${rev}";
      rev = "e3832a84a56314874b4a77fe1647afc662226ab1";
      repoRoot = pkgs.fetchFromGitHub {
        inherit rev;
        owner = "proofdict";
        repo = "proofdict";
        sha256 = "sha256-lK2S+13/iq7FJu09QQZDHBP4B+lejeCYFWwPMnO0wbQ=";
      };
    in pkgs.stdenvNoCC.mkDerivation {
      inherit pname version;
      src = repoRoot;

      offlineCache = pkgs.fetchYarnDeps {
        yarnLock = "${repoRoot}/yarn.lock";
        hash = "sha256-wVV/y5TlO/rdcnuk96rvNrUlkSbeeG7nPR7Muu5ahqM=";
      };

      nativeBuildInputs = (with pkgs; [nodejs yarn]) ++ (with pkgs; [
        yarnBuildHook
        yarnConfigHook
        # yarnInstallHook

        jq
      ]);

      patches = [(pkgs.writeText "change-cache-directory" ''
diff --git a/packages/@proofdict/textlint-rule-proofdict/src/dictionary-storage.ts b/packages/@proofdict/textlint-rule-proofdict/src/dictionary-storage.ts
index 6c3e748..dbaf163 100644
--- a/packages/@proofdict/textlint-rule-proofdict/src/dictionary-storage.ts
+++ b/packages/@proofdict/textlint-rule-proofdict/src/dictionary-storage.ts
@@ -7,7 +7,8 @@ type StorageSchema = {
 };
 const storage = kvsEnvStorage<StorageSchema>({
     name: "prooddict",
-    version: 1
+    version: 1,
+    storeFilePath: "${proofdictCacheLocation}"
 });
 export const openStorage = () => {
     return storage;

'')
      ];

      # By default cannot load "textlint-rule-preset-ja-spacing" because the entrypoint is missing on project root.
      # Thus add "main" section to package.json
      # See postInstall.
      postPatch = postPatchCommon + ''
        # Replace "lerna run build" to "yarn workspaces run build" for monorepo management
        # because lerna fails on NixOS.
        jq '.scripts.build = "yarn workspaces run build" | . + {"name": "${pname}", "version": "${version}", "main": "lib/${pname}.js"}' \
          package.json > package.json.tmp
        mv package.json{.tmp,}

        # Remove unused and failed package,
        rm -rf website
      '';

      preBuild = ''
        # Remove unused and failed package,
        # but ulid which is depended by editor must be installed for build.
        rm -rf \
          packages/@proofdict/editor \
          packages/@proofdict/tester-cli
      '';
      buildPhase = ''
        runHook preBuild

        # The workaround of tester build error "@proofdict/types"
        yarn --cwd packages/@proofdict/types build
        yarn --offline build

        runHook postBuild
      '';

      # yarnInstallHook executes "yarn pack", and it includes the files except "yarn build" results.
      # (e.g. lib/index.js as entrypoint is NOT included.)
      #
      # Based on https://github.com/NixOS/nixpkgs/blob/f771eb401a46846c1aebd20552521b233dd7e18b/pkgs/by-name/te/textlint-rule-preset-ja-technical-writing/package.nix#L65
      installPhase = ''
        runHook preInstall

        yarn install --ignore-engines --ignore-platform --ignore-scripts --no-progress --non-interactive --offline \
          --frozen-lockfile --force --production=true

        mkdir -p $out/lib/node_modules/${pname}
        cp -r . $out/lib/node_modules/${pname}

        runHook postInstall
      '';

      # The entrypoint of "textlint-rule-preset-ja-spacing" is in "packages/textlint-rule-preset-ja-spacing".
      postInstall = ''
        # Create entrypoint
        cp -r $out/lib/node_modules/${pname}/packages/@proofdict/${pname}/lib \
          $out/lib/node_modules/${pname}/

        # Add deps for monorepo.
        cp -r $out/lib/node_modules/${pname}/packages/@proofdict/${pname}/node_modules/* \
          $out/lib/node_modules/${pname}/node_modules/
      '';
    })
  ])
