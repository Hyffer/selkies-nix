# https://github.com/selkies-project/pixelflux/tree/2.2.3

{
  pkgs,
  lib,
  fetchFromGitHub,

  buildPythonPackage,
  pythonOlder,

  cargo,
  rustPlatform,
  rustc,
  pkg-config,
  cmake,
  nasm,

  autoPatchelfHook,
  autoAddDriverRunpath,

  setuptools,
  setuptools-rust,
  wheel,
}:

assert lib.assertMsg (lib.versionAtLeast rustc.version "1.89")
  "selkies-pixelflux requires rustc >= 1.89";

assert lib.assertMsg (lib.versionAtLeast cargo.version "1.89")
  "selkies-pixelflux requires cargo >= 1.89";

assert lib.assertMsg (lib.versionAtLeast setuptools.version "61.0")
  "selkies-pixelflux requires setuptools >= 61.0";

buildPythonPackage rec {
  pname = "selkies-pixelflux";
  version = "2.2.3";
  pyproject = true;

  # Supports Python 3.9+
  disabled = pythonOlder "3.9";

  src = fetchFromGitHub {
    owner = "selkies-project";
    repo = "pixelflux";
    rev = "${version}";
    hash = "sha256-8QNc5fdN5X2XiLusLPSWAvod5ZTteupjViocS9nwDwA=";
  };

  cargoRoot = "pixelflux";
  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit
      pname
      version
      src
      cargoRoot
      ;
    hash = "sha256-qjdsyVTWf+JZiu0Pklk64W7RQbU1k8+vpa9rzIW8f3Q=";
  };

  build-system = [
    setuptools
    setuptools-rust
    wheel
  ];

  nativeBuildInputs = [
    cargo
    rustPlatform.cargoSetupHook
    rustc
    pkg-config

    # "`libjpeg-turbo` — and, in a GPL-free build, `openh264` —
    # C sources are vendored and built by their Rust `-sys` crates,
    # so `cmake` and `nasm` are required, but no system copies of those libraries are used."
    cmake
    nasm
    rustPlatform.bindgenHook

    autoPatchelfHook
    autoAddDriverRunpath # add `/run/opengl-driver/lib`
  ];

  dontUseCmakeConfigure = true;

  buildInputs = with pkgs; [
    x264
    x265
    libvpx
    svt-av1
    dav1d
    libde265
    pixman
    libx11
    libxext
    libxfixes
    libdrm
    libinput
    libxkbcommon
    libgbm
    mesa
    wayland
  ];

  # There are some libraries `dlopen` at run time but not linked:
  # https://github.com/selkies-project/pixelflux/blob/946b8f6988186f234ed70b967b8d4709352a5f47/LICENSES.md#native-libraries-and-vendored-code
  #
  # Use `appendRunpaths` instead of `runtimeDependencies`,
  # because the latter only applies to dynamic executable, not to shared library.
  # https://github.com/NixOS/nixpkgs/blob/ee0cccd07bd7a4a6dc85e6163919de3df3fa659e/pkgs/by-name/au/auto-patchelf/source/auto-patchelf.py#L403-L408
  appendRunpaths = [
    (lib.makeLibraryPath (
      with pkgs;
      [
        wayland
        libglvnd
        pipewire
        libva
      ]
    ))
  ];

  pythonImportsCheck = [ "pixelflux" ];

  meta = {
    description = "A performant pixel delivery pipeline for diverse sources, blending flexible and high-performance modern encoding formats.";
    homepage = "https://github.com/selkies-project/pixelflux";
    license = with lib.licenses; [
      mpl20
      gpl2Plus
    ];
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
