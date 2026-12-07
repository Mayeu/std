#!/usr/bin/env bats
# Tests of the git hooks that the lefthook pebble installs. $INSTALL is the
# shell hook of the devshell: it writes lefthook.yml and installs the hooks.

bats_require_minimum_version 1.5.0

setup() {
  load ../test_helper
  setup_repo
  commit base
  git push -q -u origin main
}

@test "a hook install from the main checkout covers a linked worktree" {
  source "$INSTALL" >/dev/null 2>&1
  [ -e lefthook.yml ]
  git worktree add -q -b feat "$TEST_DIR/worktree"
  cd "$TEST_DIR/worktree"
  [ ! -e lefthook.yml ]
  commit one "feat: one"
  run git push -q origin feat
  [ "$status" -eq 0 ]
  commit two "fixup! feat: one"
  run git push -q origin feat
  [ "$status" -ne 0 ]
  [[ "$output" == *"std-history-check: feat has a commit to fold"* ]]
}
