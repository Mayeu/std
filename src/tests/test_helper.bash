# The fixture of the bats tests: a bare remote with a `main` branch, and a
# clone of it. A test file loads it with `load ../test_helper`.

# setup_repo: makes $TEST_DIR with a bare remote and a clone, and enters the
# clone on a `main` branch with no commit.
setup_repo() {
  TEST_DIR=$(mktemp -d)
  export GIT_CONFIG_GLOBAL=$TEST_DIR/gitconfig GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
  git init -q --bare -b main "$TEST_DIR/remote.git"
  git clone -q "$TEST_DIR/remote.git" "$TEST_DIR/repo" 2>/dev/null
  cd "$TEST_DIR/repo"
  git checkout -q -b main
}

teardown() {
  rm -rf "$TEST_DIR"
}

# commit <name> [<subject>]: adds a commit that writes the file <name>.
commit() {
  echo "$1" >>"$1"
  git add "$1"
  git commit -q -m "${2:-$1}"
}
