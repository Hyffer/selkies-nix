let
  pkgs = import <nixpkgs> { };

  python = pkgs.python3.override {
    self = python;
    packageOverrides = pyfinal: pyprev: {
      pcmflux = pyfinal.callPackage ./selkies-pcmflux.nix { };
      pixelflux = pyfinal.callPackage ./selkies-pixelflux.nix { };
    };
  };

in
pkgs.mkShell {
  packages = [
    (python.withPackages (python-pkgs: [
      python-pkgs.pcmflux
      python-pkgs.pixelflux
    ]))
  ];
}
