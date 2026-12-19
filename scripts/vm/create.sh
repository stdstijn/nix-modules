#!/usr/bin/env bash
# Create a libvirt test VM that boots an installer ISO, shaped like a modern desktop (UEFI with
# Secure Boot support, TPM 2.0, VirtIO), so install, boot and disk-encryption steps can be tried
# here before real hardware. Removing the VM (and its disk) and running this again gives an
# identical one.
#
# Usage: vm-create <name> <iso>
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "usage: vm-create <name> <iso>" >&2
  exit 1
fi

name=$1
# qemu:///system runs QEMU as its own user, which can't read inside home directories. Resolving a
# `result` link gives the path in the Nix store, which everyone can read.
iso=$(realpath "$2")
# A MAC address derived from the name: libvirt's DHCP hands out addresses per MAC, so a VM that is
# removed and created again under the same name usually gets its old IP back, while VMs with
# different names don't clash. 52:54:00 is the prefix reserved for QEMU/KVM guests.
hash=$(printf '%s' "$name" | sha256sum)
mac="52:54:00:${hash:0:2}:${hash:2:2}:${hash:4:2}"

args=(
  # The system-wide libvirt daemon (not a per-user session): its default network gives the VM an
  # address the host can SSH to.
  --connect qemu:///system
  --name "$name"
  # Lets libvirt pick suitable defaults for devices we don't specify.
  --osinfo nixos-unstable

  # q35 is the modern PC chipset (PCIe); Secure Boot firmware requires it.
  --machine q35
  # UEFI firmware with Secure Boot support but no keys enrolled: it boots anything for now, and own
  # keys can be enrolled later. The firmware can't be swapped afterwards without losing the VM's
  # NVRAM, so ask for this one from the start.
  --boot "uefi,firmware.feature0.name=secure-boot,firmware.feature0.enabled=yes,firmware.feature1.name=enrolled-keys,firmware.feature1.enabled=no"
  # Software TPM 2.0 (swtpm), for measured boot and TPM disk unlocking.
  --tpm "backend.type=emulator,backend.version=2.0,model=tpm-crb"

  # Show the guest the host's real CPU: fastest, and the guest sees the same features.
  --cpu host-passthrough
  --memory 8192
  --vcpus 4

  # New 64 GiB qcow2 image in the `default` storage pool. qcow2 grows as it fills and supports
  # snapshots; VirtIO is the fast paravirtual disk (appears as /dev/vda).
  --disk "size=64,format=qcow2,bus=virtio,boot.order=1"
  # The ISO in a CD drive that stays attached (virt-install's --cdrom would treat it as install
  # media and eject it after the first boot). Booted only while the disk has nothing bootable on it,
  # like a USB stick left in a PC; after an install the disk comes first. relabel=no: libvirt would
  # otherwise chown the file to its QEMU user, even in the Nix store; it is world-readable already.
  --disk "path=$iso,device=cdrom,readonly=on,boot.order=2,source.seclabel0.model=dac,source.seclabel0.relabel=no"
  # libvirt's NAT network with DHCP; `virsh domifaddr <name>` shows the address it handed out.
  --network "network=default,model=virtio,mac=$mac"

  # virtio-gpu shown through a local SPICE display; listen=none: local viewers only, no TCP port.
  # No 3D acceleration (virgl): it needs SPICE with OpenGL, which hands the viewer GPU buffers
  # instead of pixels, and virt-manager's viewer can crash or stay black on some Wayland desktops
  # (seen on COSMIC). A desktop in the VM then renders in software, which is slower but works.
  --graphics "spice,listen=none"
  --video "virtio"

  # Define the VM with the disks above and start it, without an install phase of its own.
  --import
  # Return once the VM has started; watch it in virt-manager.
  --noautoconsole
)

virt-install "${args[@]}"
