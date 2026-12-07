#!/usr/bin/env bats
# Tests of std-commit-check against fixture repos: a bare remote with a
# `main` branch, and a clone with a conform policy that accepts only
# Conventional Commit messages of type feat or fix.

bats_require_minimum_version 1.5.0

setup() {
  load ../test_helper
  setup_repo
  cat >.conform.yaml <<'YAML'
policies:
  - type: commit
    spec:
      header:
        length: 89
      conventional:
        types: []
        scopes: []
YAML
  git add .conform.yaml
  git commit -q -m "feat: base"
  git push -q -u origin main
  git checkout -q -b feat
}

@test "a branch with only valid messages passes" {
  commit one "feat: one"
  commit two "fix: two"
  run std-commit-check
  [ "$status" -eq 0 ]
}

@test "a bad message fails and names its commit, also when it is not HEAD" {
  commit one "feat: one"
  commit two "bad message two"
  commit three "feat: three"
  sha=$(git rev-parse --short HEAD~1)
  run std-commit-check
  [ "$status" -eq 1 ]
  [[ "$output" == *"$sha bad message two"* ]]
}

@test "a commit on the base is not checked" {
  git checkout -q main
  commit old "old bad message"
  git push -q origin main
  git checkout -q -b feat2
  commit one "feat: one"
  run std-commit-check
  [ "$status" -eq 0 ]
}

@test "a merge commit is not checked" {
  commit one "feat: one"
  git checkout -q main
  commit side "feat: side"
  git checkout -q feat
  git merge -q --no-ff -m "Merge branch main" main
  run std-commit-check
  [ "$status" -eq 0 ]
}

@test "the base ref and the tip are arguments" {
  commit one "feat: one"
  git branch good
  commit two "bad message two"
  run std-commit-check origin/main good
  [ "$status" -eq 0 ]
  run std-commit-check origin/main HEAD
  [ "$status" -eq 1 ]
  run std-commit-check good HEAD
  [ "$status" -eq 1 ]
}

@test "a missing base ref is skipped with a note" {
  commit one "bad message"
  run std-commit-check origin/nope
  [ "$status" -eq 0 ]
  [[ "$output" == *"origin/nope not found"* ]]
}
