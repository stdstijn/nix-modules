# flake-parts module: the development shell for this repo
# (`nix develop`, or automatically via direnv).
{
  # perSystem is evaluated once per entry in `systems` (flake.nix).
  # `pkgs` is nixpkgs for that system, taken from our pinned nixpkgs input; `config` is the merged
  # perSystem config of all modules, used here to read what flake/git-hooks.nix defines.
  perSystem =
    { config, pkgs, ... }:
    {
      devShells.default = pkgs.mkShell {
        # Also include the git-hooks shell: its packages and the shellHook that installs the hooks.
        inputsFrom = [ config.pre-commit.devShell ];

        # Lets a flake that uses this dev shell reuse this repo's justfile: its own justfile can
        # `import? '.direnv/nix-modules.just'`. The link follows the locked nix-modules revision.
        shellHook = ''
          mkdir -p .direnv
          ln -sfn ${../justfile} .direnv/nix-modules.just
        '';

        # Tools available on PATH inside the shell.
        packages = with pkgs; [
          nixd # language server
          nixfmt # formatter
          statix # lints for anti-patterns
          deadnix # finds unused bindings and arguments
          nix-tree # dependency checker
          just # runs the recipes in ./justfile
          nh # nicer front-end for nixos-rebuild / home-manager (build, switch, diff, clean)
        ];
      };
    };
}
