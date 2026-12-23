# Our own options under `my.*`. Hosts differ in a few values (which disk, how much swap, ...);
# declaring them as typed options lets a host set each one in a single line, and the shared modules
# read them.
{ lib, ... }:
{
  options.my = {
    disk = {
      enable = lib.mkEnableOption ''
        the disk layout: an EFI system partition and a LUKS2 container with btrfs subvolumes. 
        Without it, the host declares its own file systems
      '';

      device = lib.mkOption {
        type = lib.types.str;
        example = "/dev/disk/by-id/nvme-Samsung_SSD_980_PRO_1TB_S5GXNX0R123456";
        description = ''
          Whole disk that the disk layout is created on. It is wiped on install, so use a stable
          /dev/disk/by-id path on real hardware.
        '';
      };

      swapSize = lib.mkOption {
        # The format disko passes to `btrfs filesystem mkswapfile`.
        type = lib.types.strMatching "[0-9]+[KMGTP]";
        example = "32G";
        description = ''
          Size of the swapfile. Hibernation writes the contents of RAM into it, so on a machine that
          hibernates, about the RAM size is safest.
        '';
      };
    };

    impermanence.enable = lib.mkEnableOption ''
      a blank root filesystem on every boot. The initrd moves the old root aside (kept 30 days,
      to look up forgotten state) and creates an empty one; only /nix, /home and /persist keep
      their contents. Needs the disk layout from `my.disk.enable`
    '';

    snapper.enable = lib.mkEnableOption ''
      hourly btrfs snapshots of /home and /persist, thinned out over time by snapper. They bring
      back deleted or overwritten files; the system itself rolls back through its generations.
      Needs the disk layout from `my.disk.enable`
    '';

    user = {
      name = lib.mkOption {
        type = lib.types.str;
        example = "user";
        description = "Login name of the machine's main user, who administers it through sudo.";
      };

      sshKeys = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        example = [ "ssh-ed25519 AAAAC3Nza... user@laptop" ];
        description = ''
          Public SSH keys that may log in as the main user. SSH accepts keys only, so without one
          the user can log in at the console but not over the network.
        '';
      };

      hashedPassword = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = ''
          Password hash for console login and sudo, from `mkpasswd`. Ends up in the world-readable
          Nix store; prefer a password file from a secrets manager on real machines. `null` sets
          no password here.
        '';
      };
    };
  };
}
