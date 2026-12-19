# flake-parts module: the development shell for this repo
# (`nix develop`, or automatically via direnv).
{
  # perSystem is evaluated once per entry in `systems` (flake.nix).
  # `pkgs` is nixpkgs for that system, taken from our pinned nixpkgs input; `config` is the merged
  # perSystem config of all modules, used here to read what flake/git-hooks.nix defines.
  perSystem =
    { config, pkgs, ... }:
    let
      # Each script under scripts/vm/ becomes a command on PATH (vm-create, vm-snapshot, ...).
      # writeShellApplication runs shellcheck on it at build time and pins the tools it calls
      # (runtimeInputs), so it doesn't depend on what the host has installed. Only a running libvirt
      # daemon is needed from the host.
      vmScript =
        name:
        pkgs.writeShellApplication {
          name = "vm-${name}";
          runtimeInputs = [
            pkgs.coreutils # sha256sum, realpath, paste
            pkgs.gawk # awk
            pkgs.libvirt # virsh
            pkgs.virt-manager # virt-install
          ];
          text = builtins.readFile ../scripts/vm/${name}.sh;
        };

      # Same idea for scripts/install.sh. nix itself comes from the host: it must be the one
      # whose store and daemon the flake is evaluated with.
      installHost = pkgs.writeShellApplication {
        name = "install-host";
        runtimeInputs = [
          pkgs.coreutils # install, mktemp
          pkgs.nixos-anywhere
        ];
        text = builtins.readFile ../scripts/install.sh;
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
        packages =
          with pkgs;
          [
            nixd # language server
            nixfmt # formatter
            statix # lints for anti-patterns
            deadnix # finds unused bindings and arguments
            nix-tree # dependency checker
            just # runs the recipes in ./justfile
            nh # nicer front-end for nixos-rebuild / home-manager (build, switch, diff, clean)
            libvirt # virsh: manage the libvirt test VM
            nixos-anywhere # installs a flake's NixOS system on a machine over SSH (runs disko)
          ]
          # Create, snapshot, revert and remove the libvirt test VM.
          ++ map vmScript [
            "create"
            "snapshot"
            "revert"
            "destroy"
          ]
          ++ [ installHost ];
      };
    };
}
