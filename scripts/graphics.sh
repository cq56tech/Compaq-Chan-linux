#!/bin/bash
# Compaq-Chan! desktop stage 1: graphics base. Runs INSIDE the chroot.
set -euo pipefail
cd /sources/blfs

step() {   # step NAME-VERSION : unpack the tarball and enter it
  echo "== $1"
  cd /sources/blfs
  rm -rf "$1"; mkdir "$1"
  tar -xf "$(ls "$1".tar.* | head -n 1)" -C "$1" --strip-components=1
  cd "$1"
}
meson_install() {
  mkdir -p build-cc; cd build-cc
  meson setup .. --prefix=/usr --buildtype=release --wrap-mode=nofallback "$@"
  ninja
  ninja install
}
pip_install() {  # pip_install NAME-VERSION PACKAGE
  step "$1"
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps "$PWD"
  pip3 install --no-index --find-links dist --no-user "$2"
}

pip_install mako-1.4.1 Mako
pip_install pyyaml-6.0.3 PyYAML

step libxml2-2.15.3
sed -i "/'git'/,+3d" meson.build      # BLFS: the build would otherwise require git
meson_install -D history=enabled -D icu=disabled
step wayland-1.26.0;            meson_install -D documentation=false -D tests=false
step wayland-protocols-1.49;    meson_install -D tests=false
step libdrm-2.4.134;            meson_install -D udev=true -D valgrind=disabled -D intel=disabled -D tests=false
step mesa-25.2.8                 # 26.x needs LLVM for the GM45 driver; 25.2 does not
meson_install -D platforms=wayland -D gallium-drivers=crocus,softpipe -D vulkan-drivers= \
  -D llvm=disabled -D glx=disabled -D egl=enabled -D gbm=enabled -D gles2=enabled \
  -D video-codecs= -D valgrind=disabled -D libunwind=disabled
step mtdev-1.1.7
./configure --prefix=/usr --disable-static; make; make install
step libevdev-1.13.6;           meson_install -D documentation=disabled -D tests=disabled
step libinput-1.31.3
meson_install -D debug-gui=false -D tests=false -D libwacom=false -D documentation=false -D udev-dir=/usr/lib/udev
step pixman-0.46.4;             meson_install -D tests=disabled
step xkeyboard-config-2.48;     meson_install
step libxkbcommon-1.13.2
patch -Np1 -i ../libxkbcommon-1.13.2-upstream_fix-1.patch
meson_install -D enable-docs=false -D enable-x11=false
step hwdata-0.400
./configure --prefix=/usr --disable-blacklist; make install
step libdisplay-info-0.3.0;     meson_install
step seatd-0.9.3
meson_install -D server=enabled -D libseat-seatd=enabled -D libseat-logind=disabled -D man-pages=disabled
step wlroots-0.20.2
meson_install -D backends=drm,libinput -D renderers=gles2 -D allocators=gbm -D xwayland=disabled -D examples=false

cat > /etc/systemd/system/seatd.service <<'EOT'
[Unit]
Description=Seat management daemon

[Service]
ExecStart=/usr/bin/seatd -g video
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOT
systemctl enable seatd.service
rm -rf /sources/blfs/*/
echo "Graphics base ready."
