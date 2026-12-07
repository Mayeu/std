### `lefthook`

[Lefthook][lefthook] is a fast (parallel execution) and elegant git hook manager.

[lefthook]: https://github.com/evilmartians/lefthook

---

#### Definition:

```nix
{{#include ../../src/lib/cfg/lefthook.nix}}
```

#### Explanation of the `in { ... }` block

This `in { ... }` block is a **Nixago configuration record**, it tells the
Nixago block type how to generate and manage the `lefthook.yml` file.

`data = {};` is The actual lefthook config content. It's empty here because this
is just the template/scaffold, the real config data gets merged in by consumers
(e.g. in `src/local/configs.nix` or wherever this is used). Nixago deep-merges
`data` from the caller.

`hook.extra` is a Nixago hook that runs whenever the generated `lefthook.yml`
is materialized. It receives the final merged `config` (the full lefthook YAML
content as a Nix attrset) and emits a shell snippet that symlinks a Nix-built
wrapper script into the repo's hooks directory for each configured stage. The
wrapper runs `lefthook run "<stage>" "$@"` unless `$LEFTHOOK == "0"` (escape
hatch).

#### Pre-push history check

The default `data` has one `pre-push` command, `history-check`. It runs
`std-history-check --pre-push`, which reads the ref lines that git gives the
hook. For each pushed branch, the push fails when:

- the branch does not contain `origin/main`,
- the branch has a merge commit that is not on `origin/main`,
- the branch has a `fixup!`, `squash!` or `amend!` commit.

The message gives the command that fixes the branch. A delete and a tag push
are not checked. `fixup!` commits stay allowed at commit time: only the push
fails.

`std-history-check` is also on the devshell `PATH`, for CI or a manual run:
`std-history-check [<base> [<tip>]]` (default `origin/main` and `HEAD`).

lefthook caches the stdin of a hook, so the check and the built-in `git lfs
pre-push` of lefthook both get the ref lines. lefthook runs `git lfs
pre-push` only when `git-lfs` is on `PATH`, and stops the push on an LFS
failure only when the repo has a `.lfsconfig` or a `.lfs-required` file.

To turn the check off in a repo, skip it and give the reason in a comment:

```nix
lefthook = (mkNixago configs.lefthook) {
  # history-check: <the reason of the repo>
  data.pre-push.commands.history-check.skip = true;
};
```

`git push --no-verify` and `LEFTHOOK=0` skip it for one push.

#### A worktree with no devshell

`lefthook.yml` is a link that nixago writes when you enter the devshell. A
worktree that never entered the devshell has no `lefthook.yml`, and lefthook
then runs nothing. So the `pre-push` hook falls back to the config of the
install (a store file) when the worktree has no `lefthook.yml`. The history
check and `git lfs pre-push` then still run. The other stages do not fall
back: their commands (for example `treefmt`, `conform`) need the devshell
`PATH`.

Each hook runs `lefthook run --no-auto-install`. Without the flag, `lefthook
run` replaces the hooks of `hook.extra` with its own hooks, and the fallback
is lost. The `no_auto_install` config key does not stop it (lefthook 2.2.2).

#### Worktree behavior

The hooks directory is resolved via `git rev-parse --git-path hooks` rather
than the literal `.git/hooks`. Two reasons:

1. In a linked worktree, `.git` is a *file* (not a directory) pointing at
   `<main>/.git/worktrees/<name>`, so `mkdir -p .git/hooks` would fail.
2. Per [`gitrepository-layout(5)`][layout]: *"This directory is ignored if
   `$GIT_COMMON_DIR` is set and `$GIT_COMMON_DIR/hooks` will be used
   instead."* In other words, git always looks up hooks in the **common**
   gitdir, regardless of which worktree you commit from.

`--git-path hooks` returns `<common-dir>/hooks` from any worktree, so a single
install (from main checkout or any worktree) wires up hooks for every
worktree.

[layout]: https://git-scm.com/docs/gitrepository-layout

#### Lifecycle

When you run the Nixago hook (e.g. via `direnv allow` or `std` commands), it:

1. Writes `lefthook.yml` to your project root.
2. Runs `hook.extra`, which symlinks Nix-built wrapper scripts into the
   resolved hooks directory.
