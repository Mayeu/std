### `forgejochecks`

Writes the Forgejo workflow `.forgejo/workflows/std-checks.yml` in copy
mode, so the repo commits the file and Forgejo runs it. The file starts with
a comment that says so: edit the repo config, not the file. It runs on each PR
and on each push to `main`, and has two jobs:

- `history-check` runs `std-history-check` (see [`lefthook`](lefthook.md)):
  it fails on a merge commit, a `fixup!`, `squash!` or `amend!` commit, or a
  branch that does not contain its base.
- `conform` runs `std-commit-check`: it runs `conform enforce` on the message
  of each commit of the PR, not only on `HEAD`, and names each bad commit.

Each job checks out the head of the PR (not the merge commit that CI makes
for a PR) with the full history, and runs its check in the devshell with
`nix develop -c`. The devshell writes `.conform.yaml` and puts both checks on
`PATH`. The base of a PR is `origin/<target branch>`. The base of a push is
the commit before the push. The checks run in CI, so a push with
`--no-verify` also goes red.

Each `lib.dev.mkShell` devshell loads this pebble by default, so a repo gets
the workflow with no config. To turn it off, set
`nixagoDefaults.forgejochecks` to `false` in the devshell, with a comment
that gives the reason:

```nix
lib.dev.mkShell {
  # <the reason of the repo, for example: the CI runs on GitHub>
  nixagoDefaults.forgejochecks = false;
}
```

A repo that puts its own instance of the pebble in `nixago` (for example to
skip a job) gets that instance in place of the default. The devshell matches
the two by their output file, so it writes the file one time.

The jobs run on the runner label `native`. A repo with another label sets
`data.jobs.<job>.runs-on`.

Both jobs are on by default. To turn one off in a repo, skip it and give the
reason in a comment:

```nix
(lib.cfg.forgejochecks {
  # conform: <the reason of the repo>
  data.jobs.conform.skip = true;
})
```

`std-commit-check [<base> [<tip>]]` also runs by hand in the devshell
(default `origin/main` and `HEAD`).

---

#### Definition:

```nix
{{#include ../../src/lib/cfg/forgejochecks.nix}}
```
