# flake-parts module: the development shell for this repo
# (`nix develop`, or automatically via direnv).
{
  # perSystem is evaluated once per entry in `systems` (flake.nix).
  # `pkgs` is nixpkgs for that system, taken from our pinned nixpkgs input; `config` is the merged
  # perSystem config of all modules, used here to read what flake/git-hooks.nix defines.
  perSystem =
    { config, pkgs, ... }:
    let
      # Each script becomes a command on PATH. writeShellApplication runs shellcheck on it at build
      # time and pins the tools it calls (runtimeInputs), so it doesn't depend on what the host has
      # installed. Only a running libvirt daemon is needed from the host.
      vm-create = pkgs.writeShellApplication {
        name = "vm-create";
        runtimeInputs = [ pkgs.virt-manager ]; # virt-install
        text = builtins.readFile ../scripts/vm/create.sh;
      };
    in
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
          libvirt # virsh: manage the libvirt test VM
          vm-create # create the libvirt test VM (scripts/vm/create.sh)
        ];
      };
    };
}
