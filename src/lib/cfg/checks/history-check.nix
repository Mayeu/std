# std-history-check: the history check of the lefthook pre-push hook (and of
# CI). See ./history-check.sh for its interface.
{
  git,
  writeShellApplication,
}:
writeShellApplication {
  name = "std-history-check";
  runtimeInputs = [git];
  text = builtins.readFile ./common.sh + builtins.readFile ./history-check.sh;
}
