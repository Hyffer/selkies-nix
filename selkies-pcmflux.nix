# https://github.com/selkies-project/pcmflux/tree/a8fac8d
# "Uses setuptools-rust to build and package the pcmflux PyO3 extension."

# reference:
# https://github.com/NixOS/nixpkgs/blob/ee0cccd07bd7a4a6dc85e6163919de3df3fa659e/doc/languages-frameworks/rust.section.md#python-package-using-setuptools-rust-python-package-using-setuptools-rust
# https://github.com/NixOS/nixpkgs/blob/ee0cccd07bd7a4a6dc85e6163919de3df3fa659e/doc/languages-frameworks/python.section.md

{
  pkgs,
  lib,
  fetchFromGitHub,

  buildPythonPackage,
  pythonOlder,
  pythonAtLeast,

  cargo,
  rustPlatform,
  rustc,
  pkg-config,

  setuptools,
  setuptools-rust,
  wheel,
}:

assert lib.assertMsg (lib.versionAtLeast rustc.version "1.88")
  "selkies-pcmflux requires rustc >= 1.88";

assert lib.assertMsg (lib.versionAtLeast cargo.version "1.88")
  "selkies-pcmflux requires cargo >= 1.88";

assert lib.assertMsg (lib.versionAtLeast setuptools.version "61.0")
  "selkies-pcmflux requires setuptools >= 61.0";

buildPythonPackage rec {
  pname = "selkies-pcmflux";
  version = "a8fac8d";
  pyproject = true;

  # Supports Python 3.9–3.14
  disabled = pythonOlder "3.9" || pythonAtLeast "3.15";

  src = fetchFromGitHub {
    owner = "selkies-project";
    repo = "pcmflux";
    rev = "${version}";
    hash = "sha256-BOTlU9zMO7nR8/whqZQiWmvZz/irxmHrXJylV5lk+yI=";
  };

  cargoRoot = "pcmflux";
  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit
      pname
      version
      src
      cargoRoot
      ;
    hash = "sha256-/2wt5leA+tSVe+mx7CqSAQhsU+H9yEuyOEtmkzZAsbQ=";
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
  ];

  buildInputs = with pkgs; [
    libpulseaudio
    libopus
  ];

  pythonImportsCheck = [ "pcmflux" ];

  meta = {
    description = "A performant web-native audio delivery pipeline for PulseAudio and PipeWire sources.";
    homepage = "https://github.com/selkies-project/pcmflux";
    license = lib.licenses.mpl20;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
