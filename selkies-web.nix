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
    url = "https://raw.githubusercontent.com/mdqinc/SDL_GameControllerDB/55c3bc818853e77937c2373527533d7baecd42f8/gamecontrollerdb.txt";
    hash = "sha256-r/qxPpEYPZGPqW4+nvoTrAM1R55gz/Cfr+gd3k5kBws=";
  };

  webCore = buildNpmPackage rec {
    pname = "selkies-web-core";
    inherit
      version
      nodejs
      ;
    src = selkiesSrc;
    sourceRoot = "${src.name}/addons/selkies-web-core";

    postPatch = ''
      cp ${./selkies-web/selkies-web-core-lock.json} package-lock.json
    '';
    npmDepsHash = "sha256-V1e9MhL5zNaGLmVpCUutY0LT04oi8tyrx+ZHlWOUFUM=";

    # Replace internet accessing with prepared nix store object
    preBuild = ''
      substituteInPlace gendb.js \
        --replace-fail \
          "const DB_URL = 'https://raw.githubusercontent.com/mdqinc/SDL_GameControllerDB/master/gamecontrollerdb.txt';" \
          "const DB_URL = '${sdlGameControllerDB}';" \
        --replace-fail \
          "const response = await fetch(DB_URL);" \
          "const response = { ok: true, text: async () => fs.readFileSync(DB_URL, 'utf8') };"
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

    postPatch = ''
      cp ${./selkies-web/selkies-dashboard-lock.json} package-lock.json
    '';
    npmDepsHash = "sha256-RnFxIwAe7OXTcoezfrxF+EVjXhGtyi09g3GWh+n/sY8=";

    env = {
      SELKIES_INJECT = "1";
    };

    preBuild = ''
      cp ${webCore}/selkies-core.js src/selkies-core.js
    '';
    npmBuildFlags = "--ignore-scripts"; # ignore npm prebuild and postbuild
    postBuild = ''
      rm -rf dist/jsdb
      cp -r ${webCore}/jsdb dist/jsdb
    '';

    # https://github.com/selkies-project/selkies/blob/9209add4df273b53c27d863aa11a64c00092417a/scripts/ci/build-web.sh#L43-L63
    # $out is the required src/selkies/selkies_web
    installPhase = ''
      runHook preInstall
      mkdir dist/src
      cp ${webCore}/selkies-core.js dist/src/
      cp ${src}/addons/universal-touch-gamepad/universalTouchGamepad.js dist/src/
      cp -ar dist $out

      printf '%s\n' '"""Bundled web client, served by the stream server as package data."""' > $out/__init__.py
      printf '%s' '{"name":"Selkies","short_name":"Selkies","display":"fullscreen","background_color":"#000000","theme_color":"#000000","icons":[{"src":"icon-512.png","type":"image/png","sizes":"512x512"}],"start_url":"."}' > $out/manifest.json
      cp ${src}/docs/assets/logo/icon-512x512.png $out/icon-512.png
      cp ${src}/docs/assets/logo/favicon.ico $out/favicon.ico
      runHook postInstall
    '';
  };

in
webDashboard
