# flake-parts module: git pre-commit hooks. Installed by the devShell's shellHook (so automatically
# via direnv) as config-based hooks in .git/config, and also run by `nix flake check` as
# `checks.<system>.pre-commit`.
{ inputs, ... }:
{
  imports = [ inputs.git-hooks.flakeModule ];

  perSystem.pre-commit.settings.hooks = {
    # Formatting, using our treefmt-nix config (flake/formatter.nix). Stops the commit when it had
    # to change files, so you can review the changes and commit again.
    treefmt.enable = true;

    # Lints: report only, they never change files.
    statix.enable = true; # anti-patterns (`statix fix` can apply suggestions by hand)
    deadnix.enable = true; # unused bindings and arguments
  };
}
