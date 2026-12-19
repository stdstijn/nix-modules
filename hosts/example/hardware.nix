# Hardware of a QEMU VM with VirtIO disk and network.
{ modulesPath, ... }:
{
  # Without the VirtIO modules in the initrd, the VM can't see its own disk.
  imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

  nixpkgs.hostPlatform = "x86_64-linux";
}
