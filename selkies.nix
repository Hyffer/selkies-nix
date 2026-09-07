# https://github.com/selkies-project/selkies/tree/9209add4df273b53c27d863aa11a64c00092417a

{
  pkgs,
  fetchFromGitHub,
}:

let
  pname = "selkies";
  version = "9209add";

  selkiesSrc = fetchFromGitHub {
    owner = "selkies-project";
    repo = "${pname}";
    rev = "${version}";
    hash = "sha256-QOQ0q5VAV404rRe+cmcJBgBOE6XLqgNbmMDB1PmvfH8=";
  };

  nodejs = pkgs.nodejs_26;
in

pkgs.callPackage ./selkies-web.nix {
  inherit selkiesSrc version nodejs;
}
