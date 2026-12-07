# Bats tests on fixture repos. Each target is a derivation that builds only
# when its tests pass. dogfood.nix adds each target to checks.<system>.
let
  inherit (inputs) nixpkgs self;

  # suite <name> <packages> [<env>]: runs the bats files of src/tests/<name>,
  # with <packages> on PATH and the variables of <env>.
  suite = name: packages: env:
    nixpkgs.runCommand "std-${name}-tests" ({
        nativeBuildInputs = [nixpkgs.bats nixpkgs.git] ++ packages;
      }
      // env) ''
      HOME=$TMPDIR bats ${self + /src/tests}/${name}
      touch $out
    '';

  # pebble <name>: the pebble of this tree. The std input of the tests cell
  # is locked to an older commit (see update-subflake.sh).
  pebble = name: scopedImport {inherit inputs;} (self + /src/lib/cfg/${name}.nix);
  mkNixago = inputs.std.lib.dev.mkNixago;
in {
  history-check = suite "history-check" [
    (nixpkgs.callPackage (self + /src/lib/cfg/checks/history-check.nix) {})
  ] {};

  commit-check = suite "commit-check" [
    (nixpkgs.callPackage (self + /src/lib/cfg/checks/commit-check.nix) {})
  ] {};

  forgejochecks = let
    render = data: ((mkNixago (pebble "forgejochecks")) {inherit data;}).configFile;
  in
    suite "forgejochecks" ([nixpkgs.yq-go] ++ (pebble "forgejochecks").packages) {
      WORKFLOW = render {};
      WORKFLOW_SKIP = render {jobs.conform.skip = true;};
    };

  lefthook = let
    lefthook = mkNixago (pebble "lefthook") {};
  in
    suite "lefthook" [] {
      # The shell hook of the devshell: it writes lefthook.yml and installs
      # the git hooks.
      INSTALL = nixpkgs.writeText "lefthook-install" lefthook.shellHook;
    };
}
