# Shortcuts for everyday work on this repo; `just` lists them by group. Each recipe is a plain
# command you can also type yourself, so reading a recipe shows what it does.

# Defaults for the recipes below. A justfile that imports this one (see the dev shell) can set
# its own with `set allow-duplicate-variables`.
host := "example"
ssh_user := "nixos"

# List all recipes
default:
    @just --list --unsorted

# Format every file (nixfmt, just --fmt)
[group('development')]
fmt:
    nix fmt

# Lint without changing anything
[group('development')]
lint:
    statix check .
    deadnix --fail .

# Run the pre-commit hooks on what is staged, without committing
[group('development')]
hooks:
    git hook run pre-commit

# Evaluate all outputs and run all checks (formatting, hooks, VM tests)
[group('development')]
check:
    nix flake check

# List the flake's outputs
[group('flake')]
show:
    nix flake show

# Show the inputs and their locked revisions
[group('flake')]
inputs:
    nix flake metadata

# Update all inputs, or only the ones named (just update nixpkgs)
[group('flake')]
update *inputs:
    nix flake update {{ inputs }}

# Open a REPL with this flake's outputs loaded (nixosConfigurations, inputs, ...)
[group('flake')]
repl:
    nix repl .

# Build a host's system into ./result without activating it
[group('nixos')]
build host=host:
    nh os build .#{{ host }} --out-link result

# Install a host onto a machine booted from the installer; WIPES its disk (scripts/install.sh).
# keys: a folder with the host's SSH host keys, kept across reinstalls.
[doc('Install a host onto a machine booted from the installer (wipes its disk)')]
[group('nixos')]
install target host=host keys="":
    install-host {{ target }} {{ host }} {{ keys }}

# Print one setting of a host (just eval time.timeZone)
[group('nixos')]
eval option host=host:
    nix eval .#nixosConfigurations.{{ host }}.config.{{ option }}

# Print an option's documentation as this flake sees it (just doc services.openssh.enable)
[group('nixos')]
doc option host=host:
    nix eval --raw .#nixosConfigurations.{{ host }}.options.{{ option }}.description

# Build a host as a throwaway QEMU VM and start it (SSH: just vm-ssh)
[group('nixos')]
vm host=host:
    nh os build-vm .#{{ host }} -o result-vm
    ./result-vm/bin/run-*-vm

# SSH into the VM started by `just vm`; remembers no host key, as each fresh VM gets new ones
[group('nixos')]
vm-ssh user=ssh_user:
    ssh -p 2222 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null {{ user }}@127.0.0.1

# Browse what ./result (or another store path) depends on
[group('store')]
tree path="./result":
    nix-tree {{ path }}

# Total size of ./result (or another store path) including everything it depends on
[group('store')]
size path="./result":
    nix path-info --closure-size --human-readable {{ path }}

# Why does ./result depend on a package? (just why-depends ./result glibc)
[group('store')]
why-depends path package:
    nix why-depends {{ path }} $(nix eval --raw --inputs-from . nixpkgs#{{ package }})

# Search packages on search.nixos.org
[group('store')]
search query:
    nh search {{ query }}

# Delete old home generations (keep 5, and all from the last week) and unused store paths
[group('store')]
clean:
    nh clean user --keep 5 --keep-since 7d
