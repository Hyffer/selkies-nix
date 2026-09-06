# https://github.com/selkies-project/pixelflux/tree/946b8f6988186f234ed70b967b8d4709352a5f47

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
  version = "946b8f6";
  pyproject = true;

  # Supports Python 3.9+
  disabled = pythonOlder "3.9";

  src = fetchFromGitHub {
    owner = "selkies-project";
    repo = "pixelflux";
    rev = "${version}";
    hash = "sha256-yEmoI64IbE6cuyGz5i5U4xwReMe0/db0uiWEQWNvvmY=";
  };

  cargoRoot = "pixelflux";
  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit
      pname
      version
      src
      cargoRoot
      ;
    hash = "sha256-JS5xZb3QKLitVj1IB53WTR+JA00xp+SYGITqlszUwc8=";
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
  ];

  dontUseCmakeConfigure = true;

  buildInputs = with pkgs; [
    x264
    ffmpeg
    pixman
    libx11
    libxext
    libxfixes
    libva
    libdrm
    libinput
    libxkbcommon
    libgbm
    mesa
    wayland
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
