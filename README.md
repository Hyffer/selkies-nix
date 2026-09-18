# [Selkies](https://github.com/selkies-project/selkies) package for nix

Package selkies for nix, following its packaging procedure of deb, rpm and etc.

*Only tested on x86_64-linux and wayland with radeon graphics*

## Selkies' packaging process

According to the [github ci](https://github.com/selkies-project/selkies/actions/runs/34010619007), Selkies' packaging process is described as follows:

1. Obtain pixelflux and pcmflux wheels from there respective repos' ci
2. Build selkies wheel
    1. [Bundle web client](https://github.com/selkies-project/selkies/blob/9209add4df273b53c27d863aa11a64c00092417a/scripts/ci/build-web.sh)
    2. Build the wheel
3. [Create native packages](https://github.com/selkies-project/selkies/blob/9209add4df273b53c27d863aa11a64c00092417a/infra/packaging/deb.sh)
    1. Compile joystick and webcam interposer (TODO)

## Home manager module

This repo provides a home manager module to run selkies session as systemd user service. Follow instructions below:

<details>
<summary>1. Add the module to home manager config</summary>

flake.nix
```diff
{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

+   selkies.url = "github:Hyffer/selkies-nix";
  };

  outputs =
    { nixpkgs, home-manager, ... } @ inputs:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
+     pkgsOverlay = {
+       nixpkgs.overlays = [
+         inputs.selkies.overlays.selkies
+       ];
+     };
    in
    {
      homeConfigurations.<user> = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;

        modules = [
+         pkgsOverlay
+         inputs.selkies.homeManagerModules.selkiesSession
          ./home.nix
        ];
      };
    };
}
```

home.nix
```diff
{ config, pkgs, ... }:

{
  home.packages = [
+   # default terminal emulator of sway
+   pkgs.foot
  ];

+ services.selkiesSession.enable = true;
}
```
</details>

2. `home-manager switch`
3. `systemctl --user start selkies-session@8080`, then access selkies session by 8080 port

The service runs a sway window manager as default. Refer to [./selkies-session.nix](./selkies-session.nix) for more configuration options to customize it.

## Acknowledgement

Partially draw on https://github.com/aldoborrero/flycast-romm/blob/4f1162657603b3793fd12a6c5478522b48d1c55a/nix/packages/selkies/default.nix
