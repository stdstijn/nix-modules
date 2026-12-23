# Disk layout: GPT with an EFI system partition and one LUKS2 container holding btrfs. disko turns
# this into the install-time script that partitions, encrypts and formats the disk, and into the
# fileSystems, initrd LUKS and swap settings of the installed system. Enabled with `my.disk.enable`.
{
  config,
  lib,
  options,
  ...
}:
let
  cfg = config.my.disk;

  # zstd level 1 compresses nearly as well as higher levels at a fraction of the CPU time;
  # noatime avoids a metadata write (and copy-on-write) on every read.
  btrfsOptions = [
    "compress=zstd:1"
    "noatime"
  ];
in
{
  config = lib.mkIf cfg.enable {
    # Evaluation never reads these values itself, so without this a forgotten one would only show up
    # while installing.
    assertions = [
      {
        assertion = options.my.disk.device.isDefined;
        message = "my.disk.enable needs a disk: set my.disk.device.";
      }
      {
        assertion = options.my.disk.swapSize.isDefined;
        message = "my.disk.enable needs a swapfile size: set my.disk.swapSize.";
      }
    ];

    disko.devices.disk.main = {
      type = "disk";
      inherit (cfg) device;
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            # Room for several kernels + initrds per generation, and for later boot experiments.
            size = "8G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              # The bootloader keeps a random seed here; only root should be able to read it.
              mountOptions = [ "umask=0077" ];
            };
          };

          luks = {
            size = "100%";
            content = {
              type = "luks";
              name = "crypted"; # unlocked as /dev/mapper/crypted
              # Read only while formatting, never by the installed system: the installer puts the
              # passphrase here (nixos-anywhere --disk-encryption-keys), and at boot you type it.
              passwordFile = "/tmp/disk.key";
              # Pass TRIM through to the SSD. Reveals which blocks are unused, not what's in them.
              settings.allowDiscards = true;
              content = {
                type = "btrfs";
                # Overwrite a leftover filesystem signature on reinstall instead of refusing.
                extraArgs = [ "-f" ];
                # The @ prefix keeps subvolume names apart from ordinary directories.
                subvolumes = {
                  "@root" = {
                    mountpoint = "/";
                    mountOptions = btrfsOptions;
                  };
                  "@nix" = {
                    mountpoint = "/nix";
                    mountOptions = btrfsOptions;
                  };
                  "@persist" = {
                    mountpoint = "/persist";
                    mountOptions = btrfsOptions;
                  };
                  "@home" = {
                    mountpoint = "/home";
                    mountOptions = btrfsOptions;
                  };
                  # A separate subvolume, because snapshots of a subvolume with an active swapfile
                  # fail. No compress option: btrfs takes it from the first mount, so /swap shows
                  # zstd anyway, but a swapfile is NOCOW and is never compressed.
                  "@swap" = {
                    mountpoint = "/swap";
                    mountOptions = [ "noatime" ];
                    swap.swapfile.size = cfg.swapSize;
                  };
                };
              };
            };
          };
        };
      };
    };
  };
}
