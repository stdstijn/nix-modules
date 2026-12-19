# Root impermanence: state that isn't declared in the config or kept on purpose doesn't survive a
# reboot, so it can't build up unnoticed. Runs in the initrd, the only moment `/` isn't mounted yet.
{ config, lib, ... }:
let
  cfg = config.my.impermanence;
in
{
  config = lib.mkIf cfg.enable {
    # Some preserved paths (/etc/machine-id, /var/lib/nixos) are set up in the initrd, before
    # switching to the real system, so /persist must already be mounted there.
    fileSystems."/persist".neededForBoot = true;

    # The base list every host keeps. A host adds its own paths by setting the same options:
    # lists merge.
    preservation = {
      enable = true;
      preserveAt."/persist" = {
        files = [
          # Read by systemd as it starts, before the real system mounts anything.
          {
            file = "/etc/machine-id";
            inInitrd = true;
          }
          {
            file = "/var/lib/systemd/random-seed";
            how = "symlink";
            inInitrd = true;
            configureParent = true;
          }
        ]
        # Every key sshd is configured to have, so a new key type is kept too. Symlinks, because
        # sshd generates missing keys on first start and must write them through to /persist.
        ++ lib.concatMap (key: [
          {
            file = key.path;
            how = "symlink";
            configureParent = true;
          }
          {
            file = "${key.path}.pub";
            how = "symlink";
            configureParent = true;
          }
        ]) config.services.openssh.hostKeys;

        directories = [
          "/var/log"
          # When timers with Persistent= last ran, so they catch up on missed runs after a reboot.
          "/var/lib/systemd/timers"
          "/var/lib/systemd/coredump"
          # uid/gid assignments: without it, a removed and re-added user could get another uid.
          {
            directory = "/var/lib/nixos";
            inInitrd = true;
          }
        ]
        ++ lib.optional config.networking.dhcpcd.enable "/var/lib/dhcpcd"
        ++ lib.optionals config.networking.networkmanager.enable [
          "/etc/NetworkManager/system-connections"
          "/var/lib/NetworkManager"
        ];
      };
    };

    # It would try to write the machine-id into /etc itself; preservation's bind mount already
    # keeps the id (preservation's docs disable it for the same reason).
    systemd.suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];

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
