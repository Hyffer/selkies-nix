let
  pkgs = import <nixpkgs> { };
in
pkgs.callPackage ./selkies.nix { }
