#!/usr/bin/env bash
# Install a host of the flake in the current directory onto a machine booted from the installer,
# over SSH with nixos-anywhere. This WIPES the target's disk.
#
# The disk encryption passphrase is asked twice and passed through a pipe, so it never lands in a
# file or the shell history. The installer gets new host keys on every boot, so they are neither
# checked nor stored; the installed system's key is checked as usual.
#
# keys: a folder with ssh_host_*_key (+ .pub) files that become the host's SSH identity, so a
# reinstalled machine keeps its key. Placed under /persist when the host uses impermanence, since
# /etc is blank at every boot there.
#
# Usage: install-host <target-ip> <host> [keys]
set -euo pipefail

if [[ $# -lt 2 || $# -gt 3 ]]; then
  echo "usage: install-host <target-ip> <host> [keys]" >&2
  exit 1
fi

target=$1
host=$2
keys=${3:-}

# Everything in here is copied onto the new root filesystem. Removed again however the script ends.
extra=$(mktemp -d)
trap 'rm -rf "$extra"' EXIT

# Stage the SSH host keys, if any were given.
if [[ -n $keys ]]; then
  # nullglob: without matches the list is empty instead of holding the pattern itself.
  shopt -s nullglob
  found=("$keys"/ssh_host_*_key)
  shopt -u nullglob

  if [[ ${#found[@]} -eq 0 ]]; then
    echo "No ssh_host_*_key files in $keys" >&2
    exit 1
  fi

  ssh_dir="$extra/etc/ssh"
  impermanence=$(nix eval ".#nixosConfigurations.$host.config.my.impermanence.enable")
  if [[ $impermanence == true ]]; then
    ssh_dir="$extra/persist/etc/ssh"
  fi

  install -d -m 0755 "$ssh_dir"
  install -m 0600 "${found[@]}" "$ssh_dir/"
  install -m 0644 "$keys"/ssh_host_*_key.pub "$ssh_dir/"
fi

# Last chance to stop before the disk is wiped.
read -rp "This WIPES the disk of $target and installs $host on it. Type yes to continue: " answer
if [[ $answer != yes ]]; then
  exit 1
fi

read -rsp "Disk encryption passphrase: " pw && echo
read -rsp "Repeat: " pw2 && echo
if [[ $pw != "$pw2" ]]; then
  echo "The passphrases differ." >&2
  exit 1
fi

nixos-anywhere --flake ".#$host" --target-host "root@$target" \
  --ssh-option StrictHostKeyChecking=no \
  --ssh-option UserKnownHostsFile=/dev/null \
  --disk-encryption-keys /tmp/disk.key <(printf '%s' "$pw") \
  --extra-files "$extra"
