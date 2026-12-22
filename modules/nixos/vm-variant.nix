# Settings for `nh os build-vm` only (the throwaway QEMU VM); a real install ignores them. Shared so
# any host can be tried out this way before it is switched to.
{ config, lib, ... }:
{
  virtualisation.vmVariant = {
    # This VM has a plain disk without LUKS or btrfs subvolumes, so there is no @root to roll back
    # and nothing to snapshot. The initrd would wait 90 seconds for the encrypted disk on every
    # boot.
    my = {
      impermanence.enable = lib.mkForce false;
      snapper.enable = lib.mkForce false;
    };

    virtualisation = {
      # SSH into the VM with `ssh -p 2222 <user>@127.0.0.1`. Bound to localhost, so other machines
      # on the network can't reach it.
      forwardPorts = [
        {
          host = {
            address = "127.0.0.1";
            port = 2222;
          };
          guest.port = 22;
        }
      ];

      # The disk holds state (home, logs, SSH host keys), not config, so it goes in the ignored
      # .direnv/ instead of the repo root. Relative to where the VM is started; `just vm` runs from
      # the repo root.
      diskImage = "./.direnv/${config.system.name}.qcow2";
    };
  };
}
