# nixpkgs >= 26.11 derives the Zulu 25 LTS dist from sources/25.json, which already
# tracks a newer release than the pin we used to carry here.
{ pkgs, ... }:
pkgs.zulu25
