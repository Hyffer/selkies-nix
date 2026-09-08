{
  pkgs ? import <nixpkgs> { },
}:

with pkgs.python3Packages;
callPackage ./selkies.nix {
  selkies-pcmflux = callPackage ./selkies-pcmflux.nix { };
  selkies-pixelflux = callPackage ./selkies-pixelflux.nix { };
}
