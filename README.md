# nix-modules

Reusable NixOS and home-manager modules, plus the flake tooling around them. They are the shared
half of my own configuration: the mechanisms live here, my personal choices (who, where, which apps)
live in a private flake that imports this one.

It's a personal setup that I share so others can read along or borrow from it. Expect opinions and
changes; pin a revision if you depend on it.

## Try it

Requirements: Nix with flakes enabled. [direnv](https://direnv.net/) is optional but convenient.

```sh
git clone https://github.com/stdstijn/nix-modules.git
cd nix-modules
direnv allow   # or: nix develop
just vm        # builds the example host and starts it in QEMU
```

Log in as `nixos` with password `nixos` (that password exists only in this throwaway VM).
`just` lists the other commands.

## What's in it

**NixOS (`nixosModules.default`)**

- Nix with flakes; no channels. Only root is a trusted user: a host that gets unsigned builds from
  another machine (`nh os switch --target-host`) has to add its admins to
  `nix.settings.trusted-users`.
- The systemd-boot menu editor is off, so nobody at the keyboard can change the kernel command line.
- Users are declared only: `users.mutableUsers = false`. One main user in `wheel`, with fish as
  login shell.
- OpenSSH with keys only (no passwords, no root login); firewall on.
- Optional, each with its own switch below: an encrypted disk layout, a blank root on every boot, and
  snapshots of your data.
- Settings for `nixos-rebuild build-vm`: SSH forwarded to `127.0.0.1:2222`, the VM disk kept in
  `.direnv/`.

**Installer (`nixosModules.installer`)**

- A NixOS installer ISO that lets `my.user.sshKeys` in as root, for an install over SSH.

**home-manager (`homeModules.default`)**

- direnv with nix-direnv.
- git, signing commits and tags with an SSH key (set the key and identity yourself).

**Flake tooling (`flakeModules.default`, for flake-parts)**

- A dev shell with nixd, nixfmt, statix, deadnix, nh, just and nix-tree.
- `nix fmt` via treefmt (nixfmt, just).
- Pre-commit hooks (treefmt, statix, deadnix), also run by `nix flake check`.

## Options

Hosts configure the modules through a few options of their own:

| Option | Type | Default | Meaning |
|---|---|---|---|
| `my.user.name` | string | (required) | Login name of the main user |
| `my.user.sshKeys` | list of strings | `[ ]` | Public SSH keys that may log in as that user |
| `my.user.hashedPassword` | string or null | `null` | Password hash (`mkpasswd`); ends up in the Nix store |
| `my.disk.enable` | bool | `false` | Disk layout: LUKS2 with btrfs subvolumes. Without it, declare your own file systems |
| `my.disk.device` | string | (required with the layout) | Disk that is wiped on install; use `/dev/disk/by-id/…` on real hardware |
| `my.disk.swapSize` | string | (required with the layout) | Size of the swapfile, e.g. `32G` |
| `my.impermanence.enable` | bool | `false` | A blank `/` on every boot; only `/nix`, `/home` and `/persist` are kept. Needs the disk layout |
| `my.snapper.enable` | bool | `false` | Hourly and pre-switch snapshots of `/home` and `/persist`. Needs the disk layout |

`just doc my.user.sshKeys` prints an option's full description.

## Using it in your own flake

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nix-modules = {
      url = "github:stdstijn/nix-modules";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, nix-modules, ... }:
    {
      nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
        modules = [
          nix-modules.nixosModules.default
          ./hardware.nix
          {
            networking.hostName = "myhost";
            my.user = {
              name = "user";
              sshKeys = [ "ssh-ed25519 AAAA… user@laptop" ];
            };
            system.stateVersion = "26.11";
          }
        ];
      };
    };
}
```

For home-manager, add `nix-modules.homeModules.default` to the modules of your home configuration.
With flake-parts, `imports = [ nix-modules.flakeModules.default ];` gives your flake the same dev
shell, formatter and hooks.

## Layout

| Path | Contents |
|---|---|
| `flake.nix` | Inputs, and the list of `flake/` modules that define the outputs |
| `flake/modules.nix` | What this flake exports |
| `flake/` (rest) | Dev shell, formatter, git hooks, and `mkHost` for the example host |
| `modules/nixos/` | NixOS modules; `options.nix` declares the `my.*` options |
| `modules/home/` | home-manager modules |
| `hosts/example/` | Example host, used by `just vm` and the checks |
| `justfile` | Everyday commands; each recipe is a plain command you can also type yourself |

## License

[Unlicense](LICENSE): public domain.
