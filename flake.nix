{
  description = "Reusable NixOS and home-manager modules, plus the flake tooling around them";

  # Inputs: other flakes this one depends on. Their exact revisions are pinned in flake.lock.
  inputs = {
    # All packages and NixOS modules, from the rolling nixos-unstable branch.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Framework that organizes our outputs into modules (one file per output under ./flake/).
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      # Reuse our nixpkgs for flake-parts' library instead of pinning a second copy.
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    # Declarative management of the home directory (dotfiles, user packages).
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Formatter runner configured in Nix: `nix fmt` formats the whole repo.
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pre-commit hooks (formatting + lints), installed by the devShell and run by `nix flake check`.
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Disk layout declared in Nix: the same description partitions the disk on install and
    # becomes the system's fileSystems, LUKS and swap settings.
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Keeps chosen paths of the blank root on /persist, with systemd mount units and tmpfiles
    # rules instead of an activation script. Has no inputs of its own, so nothing to follow.
    preservation.url = "github:nix-community/preservation";
  };

  # Outputs: a function from the inputs to what this flake provides.
  # `inputs@{ flake-parts, ... }` names the whole attribute set `inputs`
  # and also pulls `flake-parts` out of it for direct use.
  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      # CPU architectures we build for; per-system outputs are generated for each.
      systems = [ "x86_64-linux" ];

      # Flake-parts modules that define our outputs, one file per output.
      imports = [
        ./flake/modules.nix
        ./flake/nixos.nix
        ./flake/tests.nix
      ];
    };
}
