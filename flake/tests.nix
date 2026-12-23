# flake-parts module: tests that boot a real system in a VM, run by `nix flake check` (needs KVM).
{ inputs, ... }:
let
  # Types the passphrase on the serial console, where the initrd asks for it.
  unlock = ''
    machine.wait_for_console_text("Please enter")
    machine.send_console("secretsecret\n")
  '';

  # disko's install test formats a virtual disk with this host's own layout, installs the system on
  # it and boots it, so the LUKS, btrfs and rollback settings under test are the real ones.
  impermanence = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      inputs.self.nixosModules.default
      ../hosts/example/hardware.nix
      (
        { lib, ... }:
        {
          networking.hostName = "impermanence";
          system.stateVersion = "26.11";
          users.allowNoPasswordLogin = true;
          boot.loader.systemd-boot.enable = true;

          my = {
            user.name = "nixos";
            impermanence.enable = true;
            disk = {
              enable = true;
              device = "/dev/vda";
              swapSize = "128M";
            };
          };

          disko = {
            # The test's disk is only 4 GiB, and disko puts the passphrase in this file.
            devices.disk.main.content.partitions = {
              ESP.size = lib.mkForce "512M";
              luks.content.passwordFile = lib.mkForce "/tmp/secret.key";
            };

            tests = {
              bootCommands = unlock;
              extraChecks = ''
                machine.wait_for_unit("multi-user.target")

                # State in both places, to see which one survives the reboot.
                machine.succeed("touch /forgotten /persist/kept")
                machine_id = machine.succeed("cat /etc/machine-id")

                # A service's secret, encrypted with the machine's own key.
                machine.succeed("echo hello | systemd-creds encrypt --name=t - /persist/secret")

                # Two expired roots. The first is a plain directory, which btrfs refuses to delete:
                # that must stop neither the boot nor the cleanup of the second.
                machine.succeed(
                    "mkdir -p /tmp/btrfs",
                    "mount -o subvolid=5 /dev/mapper/crypted /tmp/btrfs",
                    "mkdir /tmp/btrfs/old_roots/2000-01-01_000000",
                    "btrfs subvolume create /tmp/btrfs/old_roots/2000-01-02_000000",
                    "umount /tmp/btrfs",
                )

                machine.shutdown()
                machine.start()
                ${unlock}
                machine.wait_for_unit("multi-user.target")

                with subtest("/ is blank, /persist is kept"):
                    machine.fail("test -e /forgotten")
                    machine.succeed("test -e /persist/kept")
                    assert machine.succeed("cat /etc/machine-id") == machine_id

                with subtest("the machine's secret key is kept"):
                    assert machine.succeed("systemd-creds decrypt --name=t /persist/secret -") == "hello\n"

                with subtest("old roots are kept for a while, expired ones deleted"):
                    machine.succeed(
                        "mkdir -p /tmp/btrfs",
                        "mount -o subvolid=5 /dev/mapper/crypted /tmp/btrfs",
                        "ls /tmp/btrfs/old_roots/*/forgotten",
                        "test -e /tmp/btrfs/old_roots/2000-01-01_000000",
                    )
                    machine.fail("test -e /tmp/btrfs/old_roots/2000-01-02_000000")
              '';
            };
          };
        }
      )
    ];
  };
in
{
  perSystem.checks.impermanence = impermanence.config.system.build.installTest;
}
