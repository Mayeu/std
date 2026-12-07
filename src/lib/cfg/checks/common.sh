# The code that each std check shares. A check sets `name` and `usage`, then
# calls parse_args "$@".

# parse_args [<base> [<tip>]]: handles -h, --help and a bad option, and sets
# `base` (default origin/main) and `tip` (default HEAD).
parse_args() {
  case "${1:-}" in
  -h | --help)
    echo "usage: $usage"
    exit 0
    ;;
  -*)
    echo "usage: $usage" >&2
    exit 2
    ;;
  esac
  base=${1:-origin/main}
  tip=${2:-HEAD}
}

# has_base <base> <tip>: returns 1, with a note, when <base> is not a commit
# (a new repo, or no fetch yet). The caller then skips the check of <tip>.
has_base() {
  git rev-parse -q --verify "$1^{commit}" >/dev/null && return 0
  echo "$name: $1 not found, skip the check of $2 (run: git fetch)" >&2
  return 1
}
