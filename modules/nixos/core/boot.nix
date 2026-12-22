# Boot settings that hold for every host, whichever bootloader it picks.
{ lib, ... }:
{
  # The editor in the boot menu lets anyone at the keyboard add `init=/bin/sh` and get a root shell
  # without a password, once the disk unlocks by itself (TPM). Older generations stay selectable.
  boot.loader.systemd-boot.editor = lib.mkDefault false;
}
