#!/usr/bin/env bash
# Remove a libvirt VM completely, so vm-create can make an identical one again: its definition,
# disks (with the snapshots inside them), UEFI NVRAM and TPM state. Leftover NVRAM or TPM state
# would carry boot entries or keys from an earlier attempt into the new VM. Files in its CD drive
# are kept.
#
# Usage: vm-destroy <vm>
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: vm-destroy <vm>" >&2
  exit 1
fi

vm=$1
# The system-wide daemon that vm-create defines VMs in.
export LIBVIRT_DEFAULT_URI=qemu:///system

# Fails with a clear message if there is no such VM, before anything is asked.
virsh dominfo "$vm" >/dev/null

# There is no undo, so typing the name is required instead of a y/n.
read -rp "Delete $vm with its disk, snapshots, NVRAM and TPM state? Type its name to confirm: " answer
if [[ $answer != "$vm" ]]; then
  echo "Aborted, nothing changed." >&2
  exit 1
fi

# In virsh, `destroy` only means a hard power-off; `undefine` is what removes the VM.
if [[ $(virsh domstate "$vm") != "shut off" ]]; then
  virsh destroy "$vm"
fi
# Only the VM's own disks, by target name (vda, ...). --remove-all-storage would also delete
# whatever is in its CD drive: libvirt runs as root, so even an installer ISO in the Nix store.
disks=$(virsh domblklist "$vm" --details | awk '$2 == "disk" { print $3 }' | paste -sd,)
virsh undefine "$vm" --nvram --tpm --storage "$disks" --snapshots-metadata
