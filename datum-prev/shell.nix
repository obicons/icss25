{ pkgs ? import (fetchTarball "https://github.com/NixOS/nixpkgs/archive/a8695cbd09a7ecf3376bd62c798b9864d20f86ee.tar.gz") {} }:
#{ pkgs ? import (fetchTarball "https://github.com/NixOS/nixpkgs/archive/8b27c1239e5c421a2bbc2c65d52e4a6fbf2ff296.tar.gz") {} }:
pkgs.mkShellNoCC {
  packages = with pkgs; [
    fstar
    ocaml
    ocamlPackages.batteries
    ocamlPackages.findlib
    ocamlPackages.menhirLib
    ocamlPackages.pprint
    ocamlPackages.ppx_deriving
    ocamlPackages.ppx_deriving_yojson
    ocamlPackages.process
    ocamlPackages.sedlex
    ocamlPackages.stdint
    ocamlPackages.zarith
  ];

  shellHook = ''
     export FSTAR_HOME="${pkgs.fstar}"
     export OCAMLPATH=$FSTAR_HOME/lib:$OCAMLPATH
   '';
 }
