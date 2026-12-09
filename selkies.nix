# https://github.com/selkies-project/selkies/tree/2.2.1

{
  pkgs,
  lib,
  fetchFromGitHub,

  buildPythonApplication,
  pythonOlder,
  setuptools,
  wheel,

  # dependencies
  prometheus-client,
  msgpack,
  psutil,
  watchdog,
  pillow,
  pulsectl-asyncio,
  dnspython,
  cffi,
  cryptography,
  google-crc32c,
  pyee,
  pylibsrtp,
  pyopenssl,
  aiohttp,
  aiofiles,
  uvloop,
  nvidia-ml-py,
  importlib-resources,

  selkies-pcmflux,
  selkies-pixelflux,
}:

let
  pname = "selkies";
  version = "2.2.1";

  selkiesSrc = fetchFromGitHub {
    owner = "selkies-project";
    repo = "${pname}";
    rev = "${version}";
    hash = "sha256-RDfNzxcyqUI/tGWg7hi6gx8vesR3qPTOs0sCR0ktSS4=";
  };

  nodejs = pkgs.nodejs_26;

  selkiesWeb = pkgs.callPackage ./selkies-web.nix {
    inherit selkiesSrc version nodejs;
  };

in

assert lib.assertMsg (lib.versionAtLeast setuptools.version "42")
  "selkies requires setuptools >= 42";

buildPythonApplication rec {
  inherit
    pname
    version
    ;
  src = selkiesSrc;
  pyproject = true;

  # Supports Python 3.9+
  disabled = pythonOlder "3.9";

  # TODO: nixpkgs lacks some required python packages or versions,
  # temporarily omit them.
  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail \
        "aiohttp>=3.14.1; python_version >= '3.10'" \
        "aiohttp>=3.13.5; python_version >= '3.10'" \
      --replace-fail \
        "cryptography>=50.0.0" \
        "cryptography>=48.0.0"
  '';

  # Bundle web client
  preBuild = ''
    rm -rf src/selkies/selkies_web
    cp -ar ${selkiesWeb} src/selkies/selkies_web
    test -f src/selkies/selkies_web/index.html
  '';

  build-system = [
    setuptools
    wheel
  ];

  dependencies = [
    prometheus-client
    msgpack
    psutil
    watchdog
    pillow
    selkies-pcmflux
    selkies-pixelflux
    pulsectl-asyncio
    dnspython
    cffi
    cryptography
    google-crc32c
    pyee
    pylibsrtp
    pyopenssl
    aiohttp
    aiofiles
    uvloop
    nvidia-ml-py
  ] ++ lib.optionals (pythonOlder "3.10") [
    importlib-resources
  ];

  pythonImportsCheck = [
    "pcmflux"
    "pixelflux"
    "selkies"
  ];

  meta = {
    description = "Low-Latency Accelerated Web Remote Desktop Streaming Platform for Self-Hosting, Containers, Kubernetes, or Cloud/HPC";
    homepage = "https://github.com/selkies-project/selkies";
    license = lib.licenses.mpl20;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    mainProgram = "selkies";
  };
}
