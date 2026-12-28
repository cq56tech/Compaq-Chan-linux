#!/bin/bash
# Runs on the GitHub runner as root: mount, enter chroot, unmount
set -euo pipefail
LFS=${LFS:-/mnt/lfs}

chown -R root:root "$LFS"/{usr,lib,var,etc,bin,sbin,tools,lib64}
chown root:root "$LFS"
chmod 755 "$LFS"

cleanup() {
  for m in dev/shm dev/pts dev proc sys run; do
    if mountpoint -q "$LFS/$m"; then umount "$LFS/$m"; fi
  done
}
trap cleanup EXIT

mkdir -pv "$LFS"/{dev,proc,sys,run}
mount --bind /dev "$LFS/dev"
mount --bind /dev/pts "$LFS/dev/pts"
mount -t proc proc "$LFS/proc"
mount -t sysfs sysfs "$LFS/sys"
mount -t tmpfs tmpfs "$LFS/run"
if [ -h "$LFS/dev/shm" ]; then
  install -d -m 1777 "$LFS$(realpath /dev/shm)"
else
  mount -t tmpfs -o nosuid,nodev tmpfs "$LFS/dev/shm"
fi

install -m 755 scripts/chroot-inside.sh "$LFS/sources/chroot-inside.sh"
chroot "$LFS" /usr/bin/env -i HOME=/root TERM=xterm PATH=/usr/bin:/usr/sbin \
  MAKEFLAGS="-j$(nproc)" /bin/bash /sources/chroot-inside.sh
