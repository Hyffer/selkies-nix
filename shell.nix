let
  pkgs = import <nixpkgs> { };

  python = pkgs.python3.override {
    self = python;
    packageOverrides = pyfinal: pyprev: {
      pcmflux = pyfinal.callPackage ./selkies-pcmflux.nix { };
    };
  };

in
pkgs.mkShell {
  packages = [
    (python.withPackages (python-pkgs: [
      python-pkgs.pcmflux
    ]))
  ];
}
