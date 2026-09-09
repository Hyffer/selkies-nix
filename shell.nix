let
  pkgs = import <nixpkgs> { };

  python = pkgs.python3.override {
    self = python;
    packageOverrides = pyfinal: pyprev: {
      pcmflux = pyfinal.callPackage ./selkies-pcmflux.nix { };
      pixelflux = pyfinal.callPackage ./selkies-pixelflux.nix { };
    };
  };

  selkies = import ./default.nix { inherit pkgs; };

in
pkgs.mkShell {
  packages = [
    selkies
  ]
  ++ (with pkgs; [
    sway
    foot
    wev
    wayvnc
  ]);
}
