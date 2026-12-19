# flake-parts module: `nix fmt` via treefmt. Also adds a `checks.<system>.treefmt` check, so
# `nix flake check` fails when a file isn't formatted.
# Needs treefmt-nix's flake-parts module, which flake/modules.nix imports alongside it.
{
  perSystem = {
    treefmt = {
      # The file that marks the repository root; treefmt formats everything below it.
      projectRootFile = "flake.nix";

      # Formatters only (they rewrite files). Linters (statix, deadnix) run as git hooks instead.
      programs.nixfmt.enable = true;
      programs.just.enable = true;
    };
  };
}
