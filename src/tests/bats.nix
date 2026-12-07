# Bats tests on fixture repos. Each target is a derivation that builds only
# when its tests pass. dogfood.nix adds each target to checks.<system>.
let
  inherit (inputs) nixpkgs self;

  # suite <name> <packages>: runs the bats files of src/tests/<name>, with
  # <packages> on PATH.
  suite = name: packages:
    nixpkgs.runCommand "std-${name}-tests" {
      nativeBuildInputs = [nixpkgs.bats nixpkgs.git] ++ packages;
    } ''
      HOME=$TMPDIR bats ${self + /src/tests}/${name}
      touch $out
    '';
in {
  history-check = suite "history-check" [
    (nixpkgs.callPackage (self + /src/lib/cfg/checks/history-check.nix) {})
  ];
}
