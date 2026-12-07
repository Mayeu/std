# std-history-check: fail when a branch is not ready to push.
#
#   std-history-check [<base> [<tip>]]
#   std-history-check --pre-push [<base> | <remote> <url>]
#
# It checks the commits of <tip> (default HEAD) that are not in <base>
# (default origin/main), and fails when:
#   - <tip> does not contain <base>,
#   - one of the commits is a merge commit,
#   - one of the commits has a fixup!, squash! or amend! subject.
# Each failure prints the command that fixes it. A missing <base> (a new
# repo, or no fetch yet) skips the check with a note.
#
# --pre-push reads the ref lines of a git pre-push hook on stdin, and checks
# the tip of each pushed branch. It skips a delete and a non-branch ref (a
# tag, a note). A git pre-push hook gives <remote> <url> as args: a <remote>
# takes the base <remote>/HEAD (the default branch of the remote, for example
# origin/main), or <remote>/main when the clone has no <remote>/HEAD.

name=std-history-check
usage="std-history-check [<base> [<tip>]] | --pre-push [<base> | <remote> <url>]"

# check <base> <tip> [<label>]: prints each problem of <tip>, and returns 1
# when it finds one.
check() {
  local base=$1 tip=$2 label=${3:-$2} failed=0 merges fixups
  has_base "$base" "$label" || return 0
  if ! git merge-base --is-ancestor "$base" "$tip"; then
    printf '%s\n' \
      "$name: $label does not contain $base." \
      "  Fix: git fetch && git rebase $base" >&2
    failed=1
  fi
  merges=$(git log --merges --format='  %h %s' "$base..$tip")
  if [ -n "$merges" ]; then
    printf '%s\n' \
      "$name: $label has a merge commit:" "$merges" \
      "  Fix: git rebase $base (it drops the merge commit and keeps its changes)" >&2
    failed=1
  fi
  fixups=$(git log --no-merges --format='  %h %s' "$base..$tip" |
    grep -E '^  [0-9a-f]+ (fixup|squash|amend)! ' || true)
  if [ -n "$fixups" ]; then
    printf '%s\n' \
      "$name: $label has a commit to fold:" "$fixups" \
      "  Fix: GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash $base" >&2
    failed=1
  fi
  return "$failed"
}

pre_push() {
  local base=$1 failed=0 local_ref local_sha _remote_ref _remote_sha
  while read -r local_ref local_sha _remote_ref _remote_sha; do
    [[ $local_sha =~ ^0+$ ]] && continue
    [[ $local_ref == refs/heads/* ]] || continue
    check "$base" "$local_sha" "${local_ref#refs/heads/}" || failed=1
  done
  return "$failed"
}

# pre_push_base [<base> | <remote>]: prints the base ref of the --pre-push
# check.
pre_push_base() {
  local arg=${1:-origin/main}
  if git remote | grep -qxF -- "$arg"; then
    git rev-parse -q --verify --abbrev-ref "$arg/HEAD" || echo "$arg/main"
  else
    echo "$arg"
  fi
}

if [ "${1:-}" = --pre-push ]; then
  pre_push "$(pre_push_base "${2:-}")"
  exit
fi
parse_args "$@"
check "$base" "$tip"
