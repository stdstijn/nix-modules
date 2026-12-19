#!/usr/bin/env bash
# Save a libvirt VM's disk as a named snapshot, to return to with vm-revert: take one before every
# risky step, and an install can be retried in seconds.
#
# Only for a shut-off VM: its disk is then clean (no half-written files), and libvirt can store the
# snapshot inside the qcow2 image itself. A running UEFI VM would need external snapshots (overlay
# files), which pile up on every revert and are left behind when the VM is removed.
#
# Not included: the UEFI NVRAM (boot entries, enrolled Secure Boot keys) and the TPM state (keys
# sealed to it). A revert leaves those as they are now.
#
# Usage: vm-snapshot <vm> <snapshot>
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "usage: vm-snapshot <vm> <snapshot>" >&2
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

virsh snapshot-create-as "$vm" "$snapshot" --atomic
