# flake-parts module: `nix fmt` via treefmt. Also adds a `checks.<system>.treefmt` check, so
# `nix flake check` fails when a file isn't formatted.
{ inputs, ... }:
{
  # treefmt-nix's own flake-parts module: declares the perSystem `treefmt` options used below.
  imports = [ inputs.treefmt-nix.flakeModule ];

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
