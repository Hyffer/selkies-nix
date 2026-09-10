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

## Acknowledgement

Partially draw on https://github.com/aldoborrero/flycast-romm/blob/4f1162657603b3793fd12a6c5478522b48d1c55a/nix/packages/selkies/default.nix
