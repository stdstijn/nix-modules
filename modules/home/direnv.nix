# direnv loads a project's environment when you cd into it (via its .envrc); nix-direnv makes
# `use flake` fast by caching the devShell and protecting it from garbage collection.
{
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
}
