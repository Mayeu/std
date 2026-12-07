let
  inherit (inputs) nixpkgs;
  lib = nixpkgs.lib // builtins;

  # A worktree that never entered the devshell has no lefthook.yml, and
  # lefthook then runs nothing: no history check and no git lfs pre-push. So
  # the pre-push hook falls back to the config of the install. The other
  # stages do not: their commands (treefmt, conform) need the devshell PATH.
  # --no-auto-install keeps `lefthook run` from replacing these scripts with
  # its own hooks. The `no_auto_install` config key does not stop it.
  mkScript = configFile: stage:
    nixpkgs.writeScript "lefthook-${stage}" (''
        #!${nixpkgs.runtimeShell}
        [ "$LEFTHOOK" == "0" ] && exit 0
      ''
      + lib.optionalString (stage == "pre-push") ''
        if [ -z "''${LEFTHOOK_CONFIG:-}" ] &&
          [ ! -e "$(${lib.getExe nixpkgs.git} rev-parse --show-toplevel)/lefthook.yml" ]; then
          export LEFTHOOK_CONFIG=${configFile}
        fi
      ''
      + ''
        exec ${lib.getExe nixpkgs.lefthook} run --no-auto-install "${stage}" "$@"
      '');

  historyCheck = nixpkgs.callPackage ./checks/history-check.nix {};

  toStagesConfig = config:
    lib.removeAttrs config [
      "assert_lefthook_installed"
      "colors"
      "extends"
      "lefthook"
      "min_version"
      "no_auto_install"
      "output"
      "rc"
      "remotes"
      "skip_output"
      "source_dir"
      "source_dir_local"
      "templates"
    ];
in {
  # On by default: a push fails on a merge commit, a fixup!/squash!/amend!
  # commit, or a branch that does not contain origin/main. lefthook caches
  # stdin, so the check and the built-in git-lfs pre-push both read the ref
  # lines. To turn it off in a repo, give the reason in a comment:
  #   data.pre-push.commands.history-check.skip = true;
  data = {
    pre-push.commands.history-check = {
      run = "${lib.getExe historyCheck} --pre-push";
      use_stdin = true;
    };
  };
  format = "yaml";
  output = "lefthook.yml";
  packages = [nixpkgs.lefthook historyCheck];
  # Install symlinks into the resolved hooks dir, so this works from both the
  # main checkout and linked worktrees. `git rev-parse --git-path hooks`
  # returns `<common-dir>/hooks` (per gitrepository-layout(5): hooks live in
  # the common gitdir, not the per-worktree private gitdir), so a single
  # install from any worktree wires up hooks for every worktree.
  hook.extra = config: let
    stages = lib.pipe config [toStagesConfig lib.attrNames];
    configFile = (nixpkgs.formats.yaml {}).generate "lefthook.yml" config;
    links =
      lib.concatMapStringsSep "\n"
      (stage: ''ln -sf "${mkScript configFile stage}" "$_std_hooks_dir/${stage}"'')
      stages;
  in
    lib.optionalString (stages != []) ''
      _std_hooks_dir="$(${lib.getExe nixpkgs.git} rev-parse --git-path hooks)"
      mkdir -p "$_std_hooks_dir"
      ${links}
      unset _std_hooks_dir
    '';
}
