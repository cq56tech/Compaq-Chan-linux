#!/bin/bash
# Compaq-Chan! Linux - LFS 13.1-systemd, chapter 5 (cross toolchain)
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

unpack() { cd "$SRC"; rm -rf "$1"; tar -xf "$1".tar.*; cd "$1"; }

echo "== Binutils pass 1"
unpack binutils-2.47
mkdir build; cd build
../configure --prefix="$LFS/tools" --with-sysroot="$LFS" --target="$LFS_TGT" \
  --disable-nls --enable-gprofng=no --disable-werror \
  --enable-new-dtags --enable-default-hash-style=gnu
make; make install

echo "== GCC pass 1"
unpack gcc-16.2.0
tar -xf ../mpfr-4.2.2.tar.xz; mv mpfr-4.2.2 mpfr
tar -xf ../gmp-6.3.0.tar.xz;  mv gmp-6.3.0 gmp
tar -xf ../mpc-1.4.1.tar.xz;  mv mpc-1.4.1 mpc
sed -e '/m64=/s/lib64/lib/' -i gcc/config/i386/t-linux64
mkdir build; cd build
../configure --target="$LFS_TGT" --prefix="$LFS/tools" \
  --with-glibc-version=2.44 --with-sysroot="$LFS" --with-newlib \
  --without-headers --enable-default-pie --enable-default-ssp \
  --disable-fixincludes --disable-nls --disable-shared --disable-multilib \
  --disable-threads --disable-libatomic --disable-libgomp \
  --disable-libquadmath --disable-libssp --disable-libvtv \
  --disable-libstdcxx --enable-languages=c,c++
make; make install
cat ../gcc/{limitx,glimits,limity}.h > "$("$LFS_TGT"-gcc -print-file-name=include)/limits.h"

echo "== Linux API headers"
unpack linux-7.1.8
make mrproper
make headers
find usr/include -type f ! -name '*.h' -delete
cp -r usr/include "$LFS/usr"

echo "== Glibc"
unpack glibc-2.44
ln -sfn ../lib/ld-linux-x86-64.so.2 "$LFS/lib64/ld-linux-x86-64.so.2"
ln -sfn ../lib/ld-linux-x86-64.so.2 "$LFS/lib64/ld-lsb-x86-64.so.3"
patch -Np1 -i ../glibc-fhs-1.patch
patch -Np1 -i ../glibc-2.44-upstream_fixes-1.patch
mkdir build; cd build
echo "rootsbindir=/usr/sbin" > configparms
../configure --prefix=/usr --host="$LFS_TGT" --build="$(../scripts/config.guess)" \
  --disable-nscd libc_cv_slibdir=/usr/lib --enable-kernel=5.10
make
make DESTDIR="$LFS" install
sed '/RTLDLIST=/s@/usr@@g' -i "$LFS/usr/bin/ldd"

echo "== Sanity check"
echo 'int main(){}' | "$LFS_TGT"-gcc -x c - -o a.out
"$LFS_TGT"-readelf -l a.out | grep ': /lib64/ld-linux-x86-64.so.2'
rm a.out

echo "== Libstdc++"
unpack gcc-16.2.0
mkdir build; cd build
../libstdc++-v3/configure --host="$LFS_TGT" --build="$(../config.guess)" \
  CXX="$LFS_TGT-gcc" --prefix=/usr --disable-multilib --disable-nls \
  --disable-libstdcxx-pch \
  --with-gxx-include-dir="/tools/$LFS_TGT/include/c++/16.2.0"
make
make DESTDIR="$LFS" install
rm "$LFS"/usr/lib/lib{stdc++{,exp,fs},supc++}.la

echo "Toolchain ready."
