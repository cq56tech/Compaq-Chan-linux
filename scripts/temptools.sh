#!/bin/bash
# Compaq-Chan! Linux - LFS 13.1-systemd, chapter 6 (temporary tools)
set -euo pipefail
set +h
umask 022

export LFS="${LFS:-/mnt/lfs}"
export LC_ALL=POSIX
export LFS_TGT="$(uname -m)-lfs-linux-gnu"
export PATH="$LFS/tools/bin:/usr/bin"
export CONFIG_SITE="$LFS/usr/share/config.site"
export MAKEFLAGS="-j$(nproc)"
SRC="$LFS/sources"

unpack() { echo "== $1"; cd "$SRC"; rm -rf "$1"; tar -xf "$1".tar.*; cd "$1"; }
build_install() { make; make DESTDIR="$LFS" install; }
# Standard recipe: simple NAME CONFIG_GUESS_PATH [extra configure options]
simple() {
  local name=$1 guess=$2; shift 2
  unpack "$name"
  ./configure --prefix=/usr --host="$LFS_TGT" --build="$($guess)" "$@"
  build_install
}

simple m4-1.4.21 build-aux/config.guess

unpack ncurses-6.6
mkdir build
pushd build
  ../configure --prefix="$LFS/tools" AWK=gawk
  make -C include
  make -C progs tic
  install progs/tic "$LFS/tools/bin"
popd
./configure --prefix=/usr --host="$LFS_TGT" --build="$(./config.guess)" \
  --mandir=/usr/share/man --with-manpage-format=normal --with-shared \
  --without-normal --with-cxx-shared --without-debug --without-ada \
  --disable-stripping AWK=gawk
build_install
ln -sfn libncursesw.so "$LFS/usr/lib/libncurses.so"
sed -e 's/^#if.*XOPEN.*$/#if 1/' -i "$LFS/usr/include/curses.h"

unpack bash-5.3
./configure --prefix=/usr --build="$(sh support/config.guess)" \
  --host="$LFS_TGT" --without-bash-malloc --docdir=/usr/share/doc/bash-5.3
build_install
ln -sfn bash "$LFS/bin/sh"

simple coreutils-9.11 build-aux/config.guess --enable-install-program=hostname
mv "$LFS/usr/bin/chroot" "$LFS/usr/sbin"
mkdir -p "$LFS/usr/share/man/man8"
mv "$LFS/usr/share/man/man1/chroot.1" "$LFS/usr/share/man/man8/chroot.8"
sed -i 's/"1"/"8"/' "$LFS/usr/share/man/man8/chroot.8"

simple diffutils-3.12 ./build-aux/config.guess gl_cv_func_strcasecmp_works=yes

unpack file-5.48
mkdir build
pushd build
  ../configure --disable-bzlib --disable-libseccomp --disable-xzlib --disable-zlib
  make
popd
./configure --prefix=/usr --host="$LFS_TGT" --build="$(./config.guess)"
make FILE_COMPILE="$(pwd)/build/src/file"
make DESTDIR="$LFS" install
rm "$LFS/usr/lib/libmagic.la"

simple findutils-4.11.0 build-aux/config.guess --localstatedir=/var/lib/locate

unpack gawk-5.4.1
sed -i 's/extras//' Makefile.in
./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)"
build_install

simple grep-3.12 ./build-aux/config.guess

unpack gzip-1.14
./configure --prefix=/usr --host="$LFS_TGT"
build_install

simple make-4.4.1 build-aux/config.guess
simple patch-2.8 build-aux/config.guess
simple sed-4.10 ./build-aux/config.guess
simple tar-1.35 build-aux/config.guess

simple xz-5.8.3 build-aux/config.guess --disable-static --docdir=/usr/share/doc/xz-5.8.3
rm "$LFS/usr/lib/liblzma.la"

unpack binutils-2.47
sed '6031s/$add_dir//' -i ltmain.sh
mkdir build; cd build
../configure --prefix=/usr --build="$(../config.guess)" --host="$LFS_TGT" \
  --disable-nls --enable-shared --enable-gprofng=no --disable-werror \
  --enable-64-bit-bfd --enable-new-dtags --enable-default-hash-style=gnu
build_install
rm "$LFS"/usr/lib/lib{bfd,ctf,ctf-nobfd,opcodes,sframe}.{a,la}

unpack gcc-16.2.0
tar -xf ../mpfr-4.2.2.tar.xz; mv mpfr-4.2.2 mpfr
tar -xf ../gmp-6.3.0.tar.xz;  mv gmp-6.3.0 gmp
tar -xf ../mpc-1.4.1.tar.xz;  mv mpc-1.4.1 mpc
sed -e '/m64=/s/lib64/lib/' -i gcc/config/i386/t-linux64
mkdir build; cd build
../configure --build="$(../config.guess)" --host="$LFS_TGT" --target="$LFS_TGT" \
  --prefix=/usr --with-build-sysroot="$LFS" --enable-default-pie \
  --enable-default-ssp --disable-fixincludes --disable-nls --disable-multilib \
  --disable-libatomic --disable-libgomp --disable-libquadmath \
  --disable-libsanitizer --disable-libssp --disable-libvtv \
  --enable-languages=c,c++ CXX_FOR_TARGET="$LFS_TGT-gcc -nostdinc++" \
  LDFLAGS_FOR_TARGET=-L"$PWD/$LFS_TGT/libgcc" \
  target_configargs=gcc_cv_target_thread_file=posix
build_install
ln -sfn gcc "$LFS/usr/bin/cc"

echo "Temporary tools ready."
