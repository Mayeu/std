# std-commit-check: the conform check of each commit of a branch, for the CI
# job of the forgejochecks pebble. See ./commit-check.sh for its interface.
{
  conform,
  git,
  writeShellApplication,
}:
writeShellApplication {
  name = "std-commit-check";
  runtimeInputs = [conform git];
  text = builtins.readFile ./common.sh + builtins.readFile ./commit-check.sh;
}
