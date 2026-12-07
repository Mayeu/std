{std}: let
  # augmented std from the local cell
  inherit (std.lib) cfg dev;
  # outputs <shell config>: the files that the devshell writes, and the
  # sections of each CODING_STANDARDS.md.
  outputs = c:
    map (p: {
      inherit (p) output;
      sections = builtins.attrNames (p.data.sections or {});
    })
    (dev.mkShell ({name = "Test";} // c)).config.nixago;
in {
  # A devshell with no nixago gets both default pebbles.
  none = outputs {};
  # A repo pebble comes first, and the defaults follow.
  repo = outputs {nixago = [(dev.mkNixago cfg.editorconfig)];};
  # A repo instance of a default pebble replaces it: one file, with the
  # repo section.
  instance = outputs {
    nixago = [(dev.mkNixago cfg.codingstandards {data.sections."Nix" = "- x\n";})];
  };
  # A repo turns a default pebble off.
  off = outputs {nixagoDefaults.codingstandards = false;};
  offForgejo = outputs {nixagoDefaults.forgejochecks = false;};
}
