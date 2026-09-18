{
  description = "Selkies package and home-manager module";

  outputs = { self }: {
    overlays.selkies = final: prev: {
      selkies = import ./default.nix { pkgs = final; };
    };

    homeManagerModules.selkiesSession = import ./selkies-session.nix;
  };
}
