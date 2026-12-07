### `codingstandards`

Writes `CODING_STANDARDS.md` in copy mode, so the repo commits the file.
The code-review skill and an agent with no devshell read it from the tree.

Each `lib.dev.mkShell` devshell loads this pebble by default, so a repo gets
the file with no config. To turn it off, set `nixagoDefaults.codingstandards`
to `false` in the devshell, with a comment that gives the reason:

```nix
lib.dev.mkShell {
  # <the reason of the repo>
  nixagoDefaults.codingstandards = false;
}
```

A repo that puts its own instance of the pebble in `nixago` (for example to
add a section) gets that instance in place of the default. The devshell
matches the two by their output file, so it writes the file one time.

std ships a "Git history" section. A repo adds its own sections in `data.sections`.
A std section renders first, then the repo sections in name order.
To drop a std section, set it to `""`, with a comment that gives the reason.

```nix
{ inputs, cell}: let
  inherit (inputs.std) lib;
in {

  default = lib.dev.mkShell {
    /* ... */
    nixago = [
      (lib.cfg.codingstandards {
        data.sections."Nix" = ''
          - Format each Nix file with alejandra.
        '';
      })
    ];
  };
}
```

---

#### Definition:

```nix
{{#include ../../src/lib/cfg/codingstandards.nix}}
```
