#!/usr/bin/env bats
# Tests of std-history-check against fixture repos: a bare remote with a
# `main` branch and a clone that makes a feature branch on it.

bats_require_minimum_version 1.5.0

setup() {
  load ../test_helper
  setup_repo
  commit base
  git push -q -u origin main
  git checkout -q -b feat
}

# advance_main: adds a commit to main of origin, and fetches it.
advance_main() {
  git checkout -q main
  commit upstream
  git push -q origin main
  git checkout -q -
}

@test "a clean branch on origin/main passes" {
  commit one "feat: one"
  commit two "feat: two"
  run std-history-check
  [ "$status" -eq 0 ]
}

@test "a branch rebased on a new origin/main passes" {
  commit one "feat: one"
  advance_main
  git rebase -q origin/main
  run std-history-check
  [ "$status" -eq 0 ]
}

@test "a branch with a merge commit fails and gives the fix" {
  commit one "feat: one"
  advance_main
  git merge -q --no-edit origin/main
  run std-history-check
  [ "$status" -eq 1 ]
  [[ "$output" == *"merge commit"* ]]
  [[ "$output" == *"Merge remote-tracking branch 'origin/main'"* ]]
  [[ "$output" == *"git rebase origin/main"* ]]
}

@test "a branch behind origin/main fails and gives the fix" {
  commit one "feat: one"
  advance_main
  run std-history-check
  [ "$status" -eq 1 ]
  [[ "$output" == *"does not contain origin/main"* ]]
  [[ "$output" == *"git rebase origin/main"* ]]
}

@test "each of fixup!, squash! and amend! fails and gives the autosquash fix" {
  commit one "feat: one"
  for kind in fixup squash amend; do
    commit "$kind" "$kind! feat: one"
    run std-history-check
    [ "$status" -eq 1 ]
    [[ "$output" == *"$kind! feat: one"* ]]
    [[ "$output" == *"GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash origin/main"* ]]
    git reset -q --hard HEAD~1
  done
}

@test "the base ref and the tip are arguments" {
  commit one "feat: one"
  git branch good
  commit two "fixup! feat: one"
  run std-history-check origin/main good
  [ "$status" -eq 0 ]
  run std-history-check origin/main HEAD
  [ "$status" -eq 1 ]
  git tag base-tag HEAD
  run std-history-check base-tag HEAD
  [ "$status" -eq 0 ]
}

@test "a missing base ref is skipped with a note" {
  commit one "feat: one"
  run std-history-check origin/nope
  [ "$status" -eq 0 ]
  [[ "$output" == *"origin/nope not found"* ]]
}

@test "--pre-push checks each pushed branch from the git ref lines" {
  commit one "feat: one"
  git branch good
  commit two "fixup! feat: one"
  zero=0000000000000000000000000000000000000000
  good="refs/heads/good $(git rev-parse good) refs/heads/good $zero"
  bad="refs/heads/feat $(git rev-parse feat) refs/heads/feat $zero"
  run std-history-check --pre-push <<<"$good"
  [ "$status" -eq 0 ]
  run std-history-check --pre-push <<<"$good
$bad"
  [ "$status" -eq 1 ]
  [[ "$output" == *"fixup! feat: one"* ]]
}

@test "--pre-push skips a branch delete and a tag" {
  commit one "fixup! feat: one"
  git tag v1
  zero=0000000000000000000000000000000000000000
  run std-history-check --pre-push <<<"(delete) $zero refs/heads/old $(git rev-parse main)
refs/tags/v1 $(git rev-parse v1) refs/tags/v1 $zero"
  [ "$status" -eq 0 ]
}

@test "a real git push runs the check as pre-push hook" {
  hook=$(git rev-parse --git-path hooks)/pre-push
  printf '#!/bin/sh\nexec std-history-check --pre-push\n' >"$hook"
  chmod +x "$hook"
  commit one "feat: one"
  run git push -q origin feat
  [ "$status" -eq 0 ]
  commit two "fixup! feat: one"
  run git push -q origin feat
  [ "$status" -ne 0 ]
  [[ "$output" == *"fixup! feat: one"* ]]
}

@test "--pre-push takes the hook args <remote> <url> and gives the base ref of the remote" {
  git remote set-head origin main
  commit one "feat: one"
  advance_main
  git merge -q --no-edit origin/main
  hook=$(git rev-parse --git-path hooks)/pre-push
  printf '#!/bin/sh\nexec std-history-check --pre-push "$@"\n' >"$hook"
  chmod +x "$hook"
  run git push -q origin feat
  [ "$status" -ne 0 ]
  [[ "$output" == *"merge commit"* ]]
  [[ "$output" == *"Fix: git rebase origin/main "* ]]
}
