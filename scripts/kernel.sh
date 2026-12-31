#!/bin/bash
# Compaq-Chan! Linux - kernel and first-boot settings, runs INSIDE the chroot
set -euo pipefail
cd /sources
rm -rf linux-7.1.8
tar -xf linux-7.1.8.tar.xz
cd linux-7.1.8
make mrproper
make defconfig
c=scripts/config
# What systemd needs, and what must be built in to boot without an initramfs
for o in DEVTMPFS DEVTMPFS_MOUNT CGROUPS MEMCG CGROUP_BPF BPF_SYSCALL INOTIFY_USER \
  SIGNALFD TIMERFD EPOLL UNIX FHANDLE TMPFS TMPFS_POSIX_ACL AUTOFS_FS SECCOMP \
  NAMESPACES NET_NS PSI SATA_AHCI ATA_PIIX BLK_DEV_SD EXT4_FS DRM_I915 R8169 \
  USB_STORAGE IOSCHED_BFQ; do $c --enable "$o"; done
# Drivers for old Compaq laptops, loaded only when the hardware is present
for o in CFG80211 MAC80211 RT2X00 RT2800PCI ATH9K B43 BRCMSMAC RTL8192CE RTL8188EE \
  DRM_RADEON SND_HDA_INTEL HP_WMI ACPI_VIDEO USB_VIDEO_CLASS BT BT_HCIBTUSB ZRAM; do
  $c --module "$o"
done
for o in WLAN WLAN_VENDOR_RALINK WLAN_VENDOR_ATH WLAN_VENDOR_BROADCOM \
  WLAN_VENDOR_REALTEK MEDIA_SUPPORT MEDIA_USB_SUPPORT X86_PLATFORM_DEVICES; do
  $c --enable "$o"
done
$c --disable UEVENT_HELPER
# Text console on top of the graphics driver (without it the screen stays black)
for o in FB DRM_FBDEV_EMULATION FRAMEBUFFER_CONSOLE; do $c --enable "$o"; done
make olddefconfig
grep -q '^CONFIG_FRAMEBUFFER_CONSOLE=y' .config || { echo "fbcon did not get enabled"; exit 1; }
make
make modules_install
cp arch/x86/boot/bzImage /boot/vmlinuz-compaqchan
cp System.map /boot/System.map-compaqchan
cp .config /boot/config-compaqchan
cd /sources
rm -rf linux-7.1.8

echo compaqchan > /etc/hostname
echo 'LANG=en_US.UTF-8' > /etc/locale.conf
echo 'KEYMAP=us' > /etc/vconsole.conf
printf '/bin/sh\n/bin/bash\n' > /etc/shells
mkdir -p /etc/systemd/network
cat > /etc/systemd/network/10-wired.network <<'EOT'
[Match]
Name=en*

[Network]
DHCP=yes
EOT
ln -sfn /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
cat > /etc/fstab <<'EOT'
# <device>            <mount> <type> <options> <dump> <pass>
PARTUUID=CHANGE-ME    /       ext4   defaults  1      1
EOT
echo "Kernel ready."
