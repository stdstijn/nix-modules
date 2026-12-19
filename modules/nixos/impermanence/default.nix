# Root impermanence: state that isn't declared in the config or kept on purpose doesn't survive a
# reboot, so it can't build up unnoticed. Runs in the initrd, the only moment `/` isn't mounted yet.
{ config, lib, ... }:
let
  cfg = config.my.impermanence;
in
{
  config = lib.mkIf cfg.enable {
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
        # subvolid 5 is the top level: all subvolumes are visible as directories.
        mkdir -p /btrfs
        mount -o subvolid=5 /dev/mapper/crypted /btrfs

        if [[ -e /btrfs/@root ]]; then
          mkdir -p /btrfs/old_roots
          mv /btrfs/@root "/btrfs/old_roots/$(date +%Y-%m-%d_%H%M%S)"
        fi

        # Old roots are named by date, which sorts as text, so a string comparison finds the
        # expired ones. The initrd has no `find`. nullglob: no old roots means no loop at all.
        cutoff=$(date -d '30 days ago' +%Y-%m-%d)
        shopt -s nullglob
        for old in /btrfs/old_roots/*; do
          if [[ ''${old##*/} < "$cutoff" ]]; then
            # -R: systemd may have created subvolumes inside it (e.g. /var/lib/machines).
            btrfs subvolume delete -R "$old"
          fi
        done

        btrfs subvolume create /btrfs/@root
        umount /btrfs
      '';
    };
  };
}
