# A blank root on every boot: the initrd moves the old @root aside, deletes old roots after 30
# days, and creates an empty one. Runs in the initrd, the only moment `/` isn't mounted yet.
{ config, lib, ... }:
{
  config = lib.mkIf config.my.impermanence.enable {
    boot.initrd.systemd.services.rollback-root = {
      description = "Replace the root subvolume with a blank one";
      wantedBy = [ "initrd.target" ];

      # The unlocked LUKS device must exist; the real root must not be mounted yet.
      requires = [ "dev-mapper-crypted.device" ];
      after = [ "dev-mapper-crypted.device" ];
      before = [ "sysroot.mount" ];

      # Default dependencies would order it after the initrd's basic setup, too late here.
      unitConfig.DefaultDependencies = false;

      serviceConfig.Type = "oneshot";

      script = ''
        # Mount the top level of the filesystem (subvolid 5): every subvolume is visible there
        # as a directory, @root included.
        mkdir -p /btrfs
        mount -o subvolid=5 /dev/mapper/crypted /btrfs

        # Move the last boot's root aside, named after the moment it was retired.
        if [[ -e /btrfs/@root ]]; then
          mkdir -p /btrfs/old_roots
          mv /btrfs/@root "/btrfs/old_roots/$(date +%Y-%m-%d_%H%M%S)"
        fi

        # Delete old roots after 30 days. Their names are dates, which sort as text, so a string
        # comparison finds the expired ones (the initrd has no `find`).
        cutoff=$(date -d '30 days ago' +%Y-%m-%d)

        # nullglob: without old roots the loop doesn't run at all.
        shopt -s nullglob
        for old in /btrfs/old_roots/*; do
          name=''${old##*/}
          if [[ $name < "$cutoff" ]]; then
            # -R: systemd may have created subvolumes inside it (e.g. /var/lib/machines).
            btrfs subvolume delete -R "$old"
          fi
        done

        # A new, empty root for this boot.
        btrfs subvolume create /btrfs/@root
        umount /btrfs
      '';
    };
  };
}
