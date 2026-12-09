# Build selkies' web client bundle
# https://github.com/selkies-project/selkies/blob/9209add4df273b53c27d863aa11a64c00092417a/.github/workflows/build-wheel.yaml#L60-L61
# https://github.com/selkies-project/selkies/blob/9209add4df273b53c27d863aa11a64c00092417a/scripts/ci/build-web.sh

{
  selkiesSrc,
  version,

  fetchurl,
  buildNpmPackage,
  nodejs,
}:

let
  # selkies-web-core downloads this file from internet during build process
  sdlGameControllerDB = fetchurl {
    url = "https://raw.githubusercontent.com/mdqinc/SDL_GameControllerDB/e0e7f132d331019eea12ca1a9c4172f15de2fc22/gamecontrollerdb.txt";
    hash = "sha256-DtP2sNTu4XD7Y+ataQG8ZYdBj71bqZppEoSn2u7H7/s=";
  };

  webCore = buildNpmPackage rec {
    pname = "selkies-web-core";
    inherit
      version
      nodejs
      ;
    src = selkiesSrc;
    sourceRoot = "${src.name}/addons/selkies-web-core";

    npmDepsHash = "sha256-d32LdGgbCh2hdvQYscqJp3AE71uZS2HXJNliGIZnOQY=";

    # Replace internet accessing with prepared nix store object
    patches = [ ./selkies-web/gendb.patch ];
    preBuild = ''
      substituteInPlace gendb.js \
        --replace-fail '@sdlGameControllerDB@' '${sdlGameControllerDB}'
    '';

    installPhase = ''
      runHook preInstall
      cp -r dist $out
      runHook postInstall
    '';
  };

  webDashboard = buildNpmPackage rec {
    pname = "selkies-dashboard";
    inherit
      version
      nodejs
      ;
    src = selkiesSrc;
    sourceRoot = "${src.name}/addons/selkies-dashboard";

    npmDepsHash = "sha256-2Wgyh9ZycLIM6BsoDGtA623iFpRXyJ0/wZUkohftaj0=";

    env = {
      SELKIES_INJECT = "1";
    };

    preBuild = ''
      cp ${webCore}/selkies-core.js public/selkies-core.js
    '';
    npmBuildFlags = "--ignore-scripts"; # ignore npm prebuild and postbuild
    postBuild = ''
      rm -rf dist/jsdb dist/codecs
      cp -r ${webCore}/jsdb dist/jsdb
      cp -r ${webCore}/codecs dist/codecs
    '';

    # https://github.com/selkies-project/selkies/blob/9209add4df273b53c27d863aa11a64c00092417a/scripts/ci/build-web.sh#L43-L63
    # $out is the required src/selkies/selkies_web
    installPhase = ''
      runHook preInstall
      cp -r dist $out

      printf '%s\n' '"""Bundled web client, served by the stream server as package data."""' > $out/__init__.py
      printf '%s' '{"name":"Selkies","short_name":"Selkies","display":"fullscreen","background_color":"#000000","theme_color":"#000000","icons":[{"src":"icon-512.png","type":"image/png","sizes":"512x512"}],"start_url":"."}' > $out/manifest.json
      cp ${src}/docs/assets/logo/icon-512x512.png $out/icon-512.png
      cp ${src}/docs/assets/logo/favicon.ico $out/favicon.ico
      runHook postInstall
    '';
  };

in
webDashboard
