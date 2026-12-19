#!/usr/bin/env bash
# Put a libvirt VM's disk back to a snapshot from vm-snapshot. Everything written since is lost; the
# snapshot itself stays, so the same state can be returned to again.
#
# The VM must be shut off, as it was when the snapshot was taken. The UEFI NVRAM and TPM state are
# not part of the snapshot and keep their current contents.
#
# Usage: vm-revert <vm> <snapshot>
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "usage: vm-revert <vm> <snapshot>" >&2
  exit 1
fi

vm=$1
snapshot=$2
# The system-wide daemon that vm-create defines VMs in.
export LIBVIRT_DEFAULT_URI=qemu:///system

state=$(virsh domstate "$vm")
if [[ $state != "shut off" ]]; then
  echo "$vm is $state: shut it down first (poweroff inside it, or virsh shutdown $vm)" >&2
  exit 1
fi

virsh snapshot-revert "$vm" "$snapshot"
