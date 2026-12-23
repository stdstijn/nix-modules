# What survives the blank root: paths kept on /persist through nix-community/preservation, with
# systemd mount units and tmpfiles rules.
{ config, lib, ... }:
{
  config = lib.mkIf config.my.impermanence.enable {
    # Some preserved paths (/etc/machine-id, /var/lib/nixos) are set up in the initrd, before
    # switching to the real system, so /persist must already be mounted there. Only with the disk
    # layout: half a file system entry would hide the message that the layout is missing.
    fileSystems = lib.mkIf config.my.disk.enable { "/persist".neededForBoot = true; };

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

          # systemd's own state. Most of all the machine's secret key (credential.secret): services
          # encrypt files with it, which nobody can read anymore once it is gone. Also when timers
          # last ran, crash dumps, the random seed and the last known time.
          {
            directory = "/var/lib/systemd";
            inInitrd = true;
          }

          # uid/gid assignments: without it, a removed and re-added user could get another uid.
          {
            directory = "/var/lib/nixos";
            inInitrd = true;
          }
        ]

        ++ lib.optional config.networking.dhcpcd.enable "/var/lib/dhcpcd"

        ++ lib.optionals config.networking.networkmanager.enable [
          # Wi-Fi passwords and VPN secrets.
          {
            directory = "/etc/NetworkManager/system-connections";
            mode = "0700";
          }
          "/var/lib/NetworkManager"
        ]

        # Paired devices with their keys.
        ++ lib.optional config.hardware.bluetooth.enable {
          directory = "/var/lib/bluetooth";
          mode = "0700";
        }

        # The chosen power profile.
        ++ lib.optionals config.services.power-profiles-daemon.enable [
          "/var/lib/power-profiles-daemon"
        ];
      };
    };

    # It would try to write the machine-id into /etc itself; preservation's bind mount already
    # keeps the id (preservation's docs disable it for the same reason).
    systemd.suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];
  };
}
