# std-commit-check: run conform on the message of each commit of a branch.
#
#   std-commit-check [<base> [<tip>]]
#
# It checks each commit of <tip> (default HEAD) that is not in <base>
# (default origin/main), with the .conform.yaml of the current directory. A
# merge commit is not checked: std-history-check refuses it. `conform
# enforce` alone checks only HEAD, so a bad message under a good one passes.
# It fails when one message fails, names each bad commit, and prints the fix.
# A missing <base> (a new repo, or no fetch yet) skips the check with a note.

name=std-commit-check
usage="std-commit-check [<base> [<tip>]]"

parse_args "$@"
has_base "$base" "$tip" || exit 0

msg=$(mktemp)
trap 'rm -f "$msg"' EXIT

failed=0
for sha in $(git rev-list --no-merges --reverse "$base..$tip"); do
  git log -1 --format=%B "$sha" >"$msg"
  if ! out=$(conform enforce --commit-msg-file "$msg" 2>&1); then
    printf '%s\n' \
      "$name: conform refuses the message of $(git log -1 --format='%h %s' "$sha"):" \
      "$out" \
      "  Fix: git commit --fixup=reword:$(git rev-parse --short "$sha")" \
      "       GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash $base" >&2
    failed=1
  fi
done
exit "$failed"
