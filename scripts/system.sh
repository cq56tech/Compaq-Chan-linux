#!/bin/bash
# Compaq-Chan! Linux - LFS chapter 8, runs INSIDE the chroot (no test suites)
set -euo pipefail
cd /sources

run_section() {   # $1 = title, $2 = tarball name (may be empty); commands in /sources/.section.sh
  echo "::group::$1"
  cd /sources
  local dir="" file
  if [ -n "$2" ]; then
    file=$(find . -maxdepth 1 -iname "$2.tar.*" | head -n 1)
    [ -n "$file" ] || { echo "Missing tarball: $2"; exit 1; }
    dir=$(tar -tf "$file" | sed -n '1{s@^\./@@;s@/.*@@;p}')
    rm -rf "$dir"
    tar -xf "$file"
    cd "$dir"
  else
    cd /
  fi
  bash -e /sources/.section.sh || { echo "FAILED: $1"; exit 1; }
  cd /sources
  if [ -n "$dir" ]; then rm -rf "$dir"; fi
  echo "::endgroup::"
}

cat > /sources/.section.sh <<'SECTION_END'
rm -v man3/crypt*
make -R GIT=false prefix=/usr install
SECTION_END
run_section '8.3 Man-pages-6.18' 'man-pages-6.18'

cat > /sources/.section.sh <<'SECTION_END'
cp -v services protocols /etc
SECTION_END
run_section '8.4 Iana-Etc-20260805' 'iana-etc-20260805'

cat > /sources/.section.sh <<'SECTION_END'
patch -Np1 -i ../glibc-fhs-1.patch
patch -Np1 -i ../glibc-2.44-upstream_fixes-1.patch
mkdir -v build
cd       build
../configure --prefix=/usr                   \
             --disable-werror                \
             --disable-nscd                  \
             libc_cv_slibdir=/usr/lib        \
             --enable-stack-protector=strong \
             --enable-kernel=5.10
make
touch /etc/ld.so.conf
sed '/test-installation/s@$(PERL)@echo not running@' -i ../Makefile
make install
sed '/RTLDLIST=/s@/usr@@g' -i /usr/bin/ldd
localedef -i C -f UTF-8 C.UTF-8
localedef -i cs_CZ -f UTF-8 cs_CZ.UTF-8
localedef -i de_DE -f ISO-8859-1 de_DE
localedef -i de_DE@euro -f ISO-8859-15 de_DE@euro
localedef -i de_DE -f UTF-8 de_DE.UTF-8
localedef -i el_GR -f ISO-8859-7 el_GR
localedef -i en_GB -f ISO-8859-1 en_GB
localedef -i en_GB -f UTF-8 en_GB.UTF-8
localedef -i en_HK -f ISO-8859-1 en_HK
localedef -i en_PH -f ISO-8859-1 en_PH
localedef -i en_US -f ISO-8859-1 en_US
localedef -i en_US -f UTF-8 en_US.UTF-8
localedef -i es_ES -f ISO-8859-15 es_ES@euro
localedef -i es_MX -f ISO-8859-1 es_MX
localedef -i fa_IR -f UTF-8 fa_IR
localedef -i fr_FR -f ISO-8859-1 fr_FR
localedef -i fr_FR@euro -f ISO-8859-15 fr_FR@euro
localedef -i fr_FR -f UTF-8 fr_FR.UTF-8
localedef -i is_IS -f ISO-8859-1 is_IS
localedef -i is_IS -f UTF-8 is_IS.UTF-8
localedef -i it_IT -f ISO-8859-1 it_IT
localedef -i it_IT -f ISO-8859-15 it_IT@euro
localedef -i it_IT -f UTF-8 it_IT.UTF-8
localedef -i ja_JP -f EUC-JP ja_JP
localedef -i ja_JP -f UTF-8 ja_JP.UTF-8
localedef -i nl_NL@euro -f ISO-8859-15 nl_NL@euro
localedef -i ru_RU -f KOI8-R ru_RU.KOI8-R
localedef -i ru_RU -f UTF-8 ru_RU.UTF-8
localedef -i se_NO -f UTF-8 se_NO.UTF-8
localedef -i ta_IN -f UTF-8 ta_IN.UTF-8
localedef -i tr_TR -f UTF-8 tr_TR.UTF-8
localedef -i az_AZ -f UTF-8 az_AZ.UTF-8
localedef -i zh_CN -f GB18030 zh_CN.GB18030
localedef -i zh_HK -f BIG5-HKSCS zh_HK.BIG5-HKSCS
localedef -i zh_TW -f UTF-8 zh_TW.UTF-8
cat > /etc/nsswitch.conf << "EOF"
# Begin /etc/nsswitch.conf

passwd: files systemd
group: files systemd
shadow: files systemd

hosts: mymachines resolve [!UNAVAIL=return] files myhostname dns
networks: files

protocols: files
services: files
ethers: files
rpc: files

# End /etc/nsswitch.conf
EOF
tar -xf ../../tzdata2026c.tar.gz

ZONEINFO=/usr/share/zoneinfo
mkdir -pv $ZONEINFO/{posix,right}

for tz in etcetera southamerica northamerica europe africa antarctica  \
          asia australasia backward; do
    zic -L /dev/null   -d $ZONEINFO       ${tz}
    zic -L /dev/null   -d $ZONEINFO/posix ${tz}
    zic -L leapseconds -d $ZONEINFO/right ${tz}
done

cp -v zone.tab zone1970.tab iso3166.tab $ZONEINFO
zic -d $ZONEINFO -p Asia/Baku
unset ZONEINFO tz
cat > /etc/ld.so.conf << "EOF"
# Begin /etc/ld.so.conf
/usr/local/lib
/opt/lib

EOF
cat >> /etc/ld.so.conf << "EOF"
# Add an include directory
include /etc/ld.so.conf.d/*.conf

EOF
mkdir -pv /etc/ld.so.conf.d
ln -sfv /usr/share/zoneinfo/Asia/Baku /etc/localtime
SECTION_END
run_section '8.5 Glibc-2.44' 'glibc-2.44'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr
make
make install
rm -fv /usr/lib/libz.a
SECTION_END
run_section '8.6 Zlib-1.3.2' 'zlib-1.3.2'

cat > /sources/.section.sh <<'SECTION_END'
patch -Np1 -i ../bzip2-1.0.8-install_docs-1.patch
sed -i 's@\(ln -s -f \)$(PREFIX)/bin/@\1@' Makefile
sed -i "s@(PREFIX)/man@(PREFIX)/share/man@g" Makefile
make -f Makefile-libbz2_so
make clean
make
make PREFIX=/usr install
cp -av libbz2.so.* /usr/lib
ln -sfv libbz2.so.1.0.8 /usr/lib/libbz2.so
ln -sfv libbz2.so.1.0.8 /usr/lib/libbz2.so.1
cp -v bzip2-shared /usr/bin/bzip2
for i in /usr/bin/{bzcat,bunzip2}; do
  ln -sfv bzip2 $i
done
rm -fv /usr/lib/libbz2.a
SECTION_END
run_section '8.7 Bzip2-1.0.8' 'bzip2-1.0.8'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/xz-5.8.3
make
make install
SECTION_END
run_section '8.8 Xz-5.8.3' 'xz-5.8.3'

cat > /sources/.section.sh <<'SECTION_END'
make BUILD_STATIC=no PREFIX=/usr
make BUILD_STATIC=no PREFIX=/usr install
SECTION_END
run_section '8.9 Lz4-1.10.0' 'lz4-1.10.0'

cat > /sources/.section.sh <<'SECTION_END'
make prefix=/usr
make prefix=/usr install
rm -v /usr/lib/libzstd.a
SECTION_END
run_section '8.10 Zstd-1.5.7' 'zstd-1.5.7'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr
make
make install
SECTION_END
run_section '8.11 File-5.48' 'file-5.48'

cat > /sources/.section.sh <<'SECTION_END'
sed -i '/MV.*old/d' Makefile.in
sed -i '/{OLDSUFF}/c:' support/shlib-install
sed -i 's/-Wl,-rpath,[^ ]*//' support/shobj-conf
sed -e '270a\
     else\
       chars_avail = 1;'      \
    -e '288i\   result = -1;' \
    -i.orig input.c
./configure --prefix=/usr    \
            --disable-static \
            --with-curses    \
            --docdir=/usr/share/doc/readline-8.3
make SHLIB_LIBS="-lncursesw"
make install
install -v -m644 doc/*.{ps,pdf,html,dvi} /usr/share/doc/readline-8.3
SECTION_END
run_section '8.12 Readline-8.3' 'readline-8.3'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr                       \
            --docdir=/usr/share/doc/pcre2-10.47 \
            --enable-unicode                    \
            --enable-jit                        \
            --enable-pcre2-16                   \
            --enable-pcre2-32                   \
            --enable-pcre2grep-libz             \
            --enable-pcre2grep-libbz2           \
            --enable-pcre2test-libreadline      \
            --disable-static
make
make install
SECTION_END
run_section '8.13 Pcre2-10.47' 'pcre2-10.47'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr
make
make install
SECTION_END
run_section '8.14 M4-1.4.21' 'm4-1.4.21'

cat > /sources/.section.sh <<'SECTION_END'
CC='gcc -std=c99' ./configure --prefix=/usr -G -O3 -r
make
make install
SECTION_END
run_section '8.15 Bc-7.0.3' 'bc-7.0.3'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/flex-2.6.4
make
make install
ln -sv flex   /usr/bin/lex
ln -sv flex.1 /usr/share/man/man1/lex.1
SECTION_END
run_section '8.16 Flex-2.6.4' 'flex-2.6.4'

cat > /sources/.section.sh <<'SECTION_END'
SRCDIR=$(pwd)
cd unix
./configure --prefix=/usr           \
            --mandir=/usr/share/man \
            --disable-rpath
make

sed -e "s|$SRCDIR/unix|/usr/lib|" \
    -e "s|$SRCDIR|/usr/include|"  \
    -i tclConfig.sh

sed -e "s|$SRCDIR/unix/pkgs/tdbc1.1.13|/usr/lib/tdbc1.1.13|" \
    -e "s|$SRCDIR/pkgs/tdbc1.1.13/generic|/usr/include|"     \
    -e "s|$SRCDIR/pkgs/tdbc1.1.13/library|/usr/lib/tcl8.6|"  \
    -e "s|$SRCDIR/pkgs/tdbc1.1.13|/usr/include|"             \
    -i pkgs/tdbc1.1.13/tdbcConfig.sh

sed -e "s|$SRCDIR/unix/pkgs/itcl4.3.7|/usr/lib/itcl4.3.7|" \
    -e "s|$SRCDIR/pkgs/itcl4.3.7/generic|/usr/include|"    \
    -e "s|$SRCDIR/pkgs/itcl4.3.7|/usr/include|"            \
    -i pkgs/itcl4.3.7/itclConfig.sh

unset SRCDIR
make install 
chmod 644 /usr/lib/libtclstub8.6.a
chmod -v u+w /usr/lib/libtcl8.6.so
make install-private-headers
ln -sfv tclsh8.6 /usr/bin/tclsh
mv -v /usr/share/man/man3/{Thread,Tcl_Thread}.3
cd ..
tar -xf ../tcl8.6.18-html.tar.gz --strip-components=1
mkdir -v -p /usr/share/doc/tcl-8.6.18
cp -v -r  ./html/* /usr/share/doc/tcl-8.6.18
SECTION_END
run_section '8.17 Tcl-8.6.18' 'tcl8.6.18-src'

cat > /sources/.section.sh <<'SECTION_END'
python3 -c 'from pty import spawn; spawn(["echo", "ok"])'
patch -Np1 -i ../expect-5.45.4-gcc15-1.patch
./configure --prefix=/usr           \
            --with-tcl=/usr/lib     \
            --enable-shared         \
            --disable-rpath         \
            --mandir=/usr/share/man \
            --with-tclinclude=/usr/include
make
make install
ln -svf expect5.45.4/libexpect5.45.4.so /usr/lib
SECTION_END
run_section '8.18 Expect-5.45.4' 'expect5.45.4'

cat > /sources/.section.sh <<'SECTION_END'
mkdir -v build
cd       build
../configure --prefix=/usr
makeinfo --html --no-split -o doc/dejagnu.html ../doc/dejagnu.texi
makeinfo --plaintext       -o doc/dejagnu.txt  ../doc/dejagnu.texi
make install
install -v -dm755  /usr/share/doc/dejagnu-1.6.3
install -v -m644   doc/dejagnu.{html,txt} /usr/share/doc/dejagnu-1.6.3
SECTION_END
run_section '8.19 DejaGNU-1.6.3' 'dejagnu-1.6.3'

cat > /sources/.section.sh <<'SECTION_END'
sed -i '/int Guess/a \
  int   j = 0;\
  char* jobs = getenv( "NINJAJOBS" );\
  if ( jobs != NULL ) j = atoi( jobs );\
  if ( j > 0 ) return j;\
' src/ninja.cc
python3 configure.py --bootstrap --verbose
install -vm755 ninja /usr/bin/
install -vDm644 misc/bash-completion /usr/share/bash-completion/completions/ninja
install -vDm644 misc/zsh-completion  /usr/share/zsh/site-functions/_ninja
SECTION_END
run_section '8.20 Ninja-1.13.2' 'ninja-1.13.2'

cat > /sources/.section.sh <<'SECTION_END'
tar -xf ../meson-1.12.0.tar.gz
mkdir build
cd    build

python3 ../meson-1.12.0/meson.py setup --prefix=/usr --buildtype=release ..
ninja
ninja install
mv /usr/share/doc/pkgconf{,-3.0.5}
ln -sv pkgconf   /usr/bin/pkg-config
ln -sv pkgconf.1 /usr/share/man/man1/pkg-config.1
SECTION_END
run_section '8.21 Pkgconf-3.0.5' 'pkgconf-3.0.5'

cat > /sources/.section.sh <<'SECTION_END'
mkdir -v build
cd       build
../configure --prefix=/usr       \
             --sysconfdir=/etc   \
             --enable-ld=default \
             --enable-plugins    \
             --enable-shared     \
             --disable-werror    \
             --enable-64-bit-bfd \
             --enable-new-dtags  \
             --with-system-zlib  \
             --with-lib-path=/usr/lib \
             --enable-default-hash-style=gnu
make tooldir=/usr
make tooldir=/usr install
rm -rfv /usr/lib/lib{bfd,ctf,ctf-nobfd,gprofng,opcodes,sframe}.a \
        /usr/share/doc/gprofng/
SECTION_END
run_section '8.22 Binutils-2.47' 'binutils-2.47'

cat > /sources/.section.sh <<'SECTION_END'
sed -i '/long long t1;/,+1s/()/(...)/' configure
./configure --host=none-linux-gnu --prefix=/usr    \
            --enable-cxx     \
            --disable-static \
            --docdir=/usr/share/doc/gmp-6.3.0
make
make html
make install
make install-html
SECTION_END
run_section '8.23 GMP-6.3.0' 'gmp-6.3.0'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr        \
            --disable-static     \
            --enable-thread-safe \
            --docdir=/usr/share/doc/mpfr-4.2.2
make
make html
make install
make install-html
SECTION_END
run_section '8.24 MPFR-4.2.2' 'mpfr-4.2.2'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/mpc-1.4.1
make
make html
make install
make install-html
SECTION_END
run_section '8.25 MPC-1.4.1' 'mpc-1.4.1'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr     \
            --disable-static  \
            --sysconfdir=/etc \
            --docdir=/usr/share/doc/attr-2.6.0
make
make install
SECTION_END
run_section '8.26 Attr-2.6.0' 'attr-2.6.0'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/acl-2.4.0
make
make install
SECTION_END
run_section '8.27 Acl-2.4.0' 'acl-2.4.0'

cat > /sources/.section.sh <<'SECTION_END'
sed -i '/install -m.*STA/d' libcap/Makefile
make prefix=/usr lib=lib
make prefix=/usr lib=lib install
SECTION_END
run_section '8.28 Libcap-2.78' 'libcap-2.78'

cat > /sources/.section.sh <<'SECTION_END'
sed -i '/strchr/s/const//' lib/crypt-{sm3,gost}-yescrypt.c
./configure --prefix=/usr                \
            --enable-hashes=strong,glibc \
            --enable-obsolete-api=no     \
            --disable-static             \
            --disable-failure-tokens
make
make install
make distclean
./configure --prefix=/usr                \
            --enable-hashes=strong,glibc \
            --enable-obsolete-api=glibc  \
            --disable-static             \
            --disable-failure-tokens
make
cp -av --remove-destination .libs/libcrypt.so.1* /usr/lib
SECTION_END
run_section '8.29 Libxcrypt-4.5.2' 'libxcrypt-4.5.2'

cat > /sources/.section.sh <<'SECTION_END'
find man -name Makefile.in -exec sed -i 's/getspnam\.3 / /' {} \;
find man -name Makefile.in -exec sed -i 's/passwd\.5 / /'   {} \;
sed -e 's:#ENCRYPT_METHOD SHA512:ENCRYPT_METHOD YESCRYPT:' \
    -e 's:/var/spool/mail:/var/mail:'                      \
    -e '/PATH=/{s@/sbin:@@;s@/bin:@@}'                     \
    -i etc/login.defs
touch /usr/bin/passwd
./configure --sysconfdir=/etc   \
            --disable-static    \
            --with-{b,yes}crypt \
            --without-libbsd    \
            --disable-logind    \
            --with-group-name-max-length=32
make
make exec_prefix=/usr install
make -C man install-man
pwconv
grpconv
mkdir -p /etc/default
useradd -D --gid 999
sed -i '/MAIL/s/yes/no/' /etc/default/useradd
touch /etc/sub{u,g}id
SECTION_END
run_section '8.30 Shadow-4.20.2' 'shadow-4.20.2'

cat > /sources/.section.sh <<'SECTION_END'
sed -i 's/extras//' Makefile.in
./configure --prefix=/usr
make
rm -f /usr/bin/gawk-5.4.1
make install
ln -sv gawk.1 /usr/share/man/man1/awk.1
install -vDm644 doc/{awkforai.txt,*.{eps,pdf,jpg}} -t /usr/share/doc/gawk-5.4.1
SECTION_END
run_section '8.31 Gawk-5.4.1' 'gawk-5.4.1'

cat > /sources/.section.sh <<'SECTION_END'
case $(uname -m) in
  x86_64)
    sed -e '/m64=/s/lib64/lib/' \
        -i.orig gcc/config/i386/t-linux64
  ;;
esac
mkdir -v build
cd       build
../configure --prefix=/usr            \
             LD=ld                    \
             --enable-languages=c,c++ \
             --enable-default-pie     \
             --enable-default-ssp     \
             --enable-host-pie        \
             --enable-targets=all     \
             --disable-multilib       \
             --disable-bootstrap      \
             --disable-fixincludes    \
             --with-system-zlib
make
ulimit -s -H unlimited
make install
chown -v -R root:root $(gcc -print-file-name=include){,-fixed}
ln -svr /usr/bin/cpp /usr/lib
ln -sv gcc.1 /usr/share/man/man1/cc.1
ln -sfvr $(gcc -print-prog-name=liblto_plugin.so) /usr/lib/bfd-plugins/
echo 'int main(){}' | cc -x c - -v -Wl,--verbose &> dummy.log
rm -v a.out dummy.log
mkdir -pv /usr/share/gdb/auto-load/usr/lib
mv -v /usr/lib/*gdb.py /usr/share/gdb/auto-load/usr/lib
SECTION_END
run_section '8.32 GCC-16.2.0' 'gcc-16.2.0'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr           \
            --mandir=/usr/share/man \
            --with-shared           \
            --without-debug         \
            --without-normal        \
            --with-cxx-shared       \
            --enable-pc-files       \
            --with-pkg-config-libdir=/usr/lib/pkgconfig
make
make DESTDIR=$PWD/dest install
sed -e 's/^#if.*XOPEN.*$/#if 1/' \
    -i dest/usr/include/curses.h
cp --remove-destination -av dest/* /
for lib in ncurses form panel menu ; do
    ln -sfv lib${lib}w.so /usr/lib/lib${lib}.so
    ln -sfv ${lib}w.pc    /usr/lib/pkgconfig/${lib}.pc
done
ln -sfv libncursesw.so /usr/lib/libcurses.so
cp -v -R doc -T /usr/share/doc/ncurses-6.6
make distclean
./configure --prefix=/usr    \
            --with-shared    \
            --without-normal \
            --without-debug  \
            --without-cxx-binding \
            --with-abi-version=5
make sources libs
cp -av lib/lib*.so.5* /usr/lib
SECTION_END
run_section '8.33 Ncurses-6.6' 'ncurses-6.6'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr
make
make html
make install
install -vDm644 doc/sed.html -t /usr/share/doc/sed-4.10
SECTION_END
run_section '8.34 Sed-4.10' 'sed-4.10'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr
make
make install
SECTION_END
run_section '8.35 Psmisc-23.7' 'psmisc-23.7'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/gettext-1.0
make
make install
chmod -v 0755 /usr/lib/preloadable_libintl.so
SECTION_END
run_section '8.36 Gettext-1.0' 'gettext-1.0'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr --docdir=/usr/share/doc/bison-3.8.2
make
make install
SECTION_END
run_section '8.37 Bison-3.8.2' 'bison-3.8.2'

cat > /sources/.section.sh <<'SECTION_END'
sed -i "s/echo/#echo/" src/egrep.sh
./configure --prefix=/usr
make
make install
SECTION_END
run_section '8.38 Grep-3.12' 'grep-3.12'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr             \
            --without-bash-malloc     \
            --with-installed-readline \
            --docdir=/usr/share/doc/bash-5.3
make
make install
SECTION_END
run_section '8.39 Bash-5.3' 'bash-5.3'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr
make
make install
rm -fv /usr/lib/libltdl.a
SECTION_END
run_section '8.40 Libtool-2.6.2' 'libtool-2.6.2'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr    \
            --disable-static \
            --enable-libgdbm-compat
make
make install
SECTION_END
run_section '8.41 GDBM-1.26' 'gdbm-1.26'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr --docdir=/usr/share/doc/gperf-3.3
make
make install
SECTION_END
run_section '8.42 Gperf-3.3' 'gperf-3.3'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/expat-2.8.3
make
make install
install -v -m644 doc/*.{html,css} /usr/share/doc/expat-2.8.3
SECTION_END
run_section '8.43 Expat-2.8.3' 'expat-2.8.3'

cat > /sources/.section.sh <<'SECTION_END'
sed -i 's/def HAVE_TERMCAP_TGETENT/ 1/' telnet/telnet.c
./configure --prefix=/usr        \
            --bindir=/usr/bin    \
            --localstatedir=/var \
            --disable-logger     \
            --disable-whois      \
            --disable-rcp        \
            --disable-rexec      \
            --disable-rlogin     \
            --disable-rsh        \
            --disable-servers
make
make install
mv -v /usr/{,s}bin/ifconfig
SECTION_END
run_section '8.44 Inetutils-2.8' 'inetutils-2.8'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr --sysconfdir=/etc
make
make install
SECTION_END
run_section '8.45 Less-704' 'less-704'

cat > /sources/.section.sh <<'SECTION_END'
export BUILD_ZLIB=False
export BUILD_BZIP2=0
sh Configure -des                                          \
             -D prefix=/usr                                \
             -D vendorprefix=/usr                          \
             -D privlib=/usr/lib/perl5/5.44/core_perl      \
             -D archlib=/usr/lib/perl5/5.44/core_perl      \
             -D sitelib=/usr/lib/perl5/5.44/site_perl      \
             -D sitearch=/usr/lib/perl5/5.44/site_perl     \
             -D vendorlib=/usr/lib/perl5/5.44/vendor_perl  \
             -D vendorarch=/usr/lib/perl5/5.44/vendor_perl \
             -D man1dir=/usr/share/man/man1                \
             -D man3dir=/usr/share/man/man3                \
             -D pager="/usr/bin/less -isR"                 \
             -D useshrplib                                 \
             -D usethreads
make
make install
unset BUILD_ZLIB BUILD_BZIP2
SECTION_END
run_section '8.46 Perl-5.44.0' 'perl-5.44.0'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr
make
make install
SECTION_END
run_section '8.47 Autoconf-2.73' 'autoconf-2.73'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr --docdir=/usr/share/doc/automake-1.18.1
make
make install
SECTION_END
run_section '8.48 Automake-1.18.1' 'automake-1.18.1'

cat > /sources/.section.sh <<'SECTION_END'
./config --prefix=/usr         \
         --openssldir=/etc/ssl \
         --libdir=lib          \
         shared                \
         zlib-dynamic
make
make INSTALL_LIBS= MANSUFFIX=ssl install
mv -v /usr/share/doc/openssl /usr/share/doc/openssl-4.0.1
cp -vfr doc/* /usr/share/doc/openssl-4.0.1
SECTION_END
run_section '8.49 OpenSSL-4.0.1' 'openssl-4.0.1'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr        \
            --disable-debuginfod \
            --enable-libdebuginfod=dummy
make -C lib
make -C libelf
make -C libelf install
install -vm644 config/libelf.pc /usr/lib/pkgconfig
rm /usr/lib/libelf.a
SECTION_END
run_section '8.50 Libelf from Elfutils-0.195' 'elfutils-0.195'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr    \
            --disable-static \
            --with-gcc-arch=x86-64
make
make install
SECTION_END
run_section '8.51 Libffi-3.8.0' 'libffi-3.8.0'

cat > /sources/.section.sh <<'SECTION_END'
python3 -m zipfile -e ../sqlite-doc-3530400.zip .
./configure --prefix=/usr     \
            --disable-static  \
            --enable-fts{4,5} \
            CPPFLAGS="-D SQLITE_ENABLE_COLUMN_METADATA=1 \
                      -D SQLITE_ENABLE_UNLOCK_NOTIFY=1   \
                      -D SQLITE_ENABLE_DBSTAT_VTAB=1     \
                      -D SQLITE_SECURE_DELETE=1"
make LDFLAGS.rpath=""
make install
cp -v -R sqlite-doc-3530400 -T /usr/share/doc/sqlite-3.53.4
SECTION_END
run_section '8.52 Sqlite-3530400' 'sqlite-autoconf-3530400'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr    \
            --disable-static \
            --docdir=/usr/share/doc/mpdecimal-4.0.1
make
make install
SECTION_END
run_section '8.53 mpdecimal-4.0.1' 'mpdecimal-4.0.1'

cat > /sources/.section.sh <<'SECTION_END'
patch -Np1 -i ../Python-3.14.7-openssl_4-1.patch
./configure --prefix=/usr          \
            --enable-shared        \
            --with-system-expat    \
            --enable-optimizations \
            --without-static-libpython
make
make install
cat > /etc/pip.conf << EOF
[global]
root-user-action = ignore
disable-pip-version-check = true
EOF
install -v -dm755 /usr/share/doc/python-3.14.7/html

tar --strip-components=1  \
    --no-same-owner       \
    --no-same-permissions \
    -C /usr/share/doc/python-3.14.7/html \
    -xvf ../python-3.14.7-docs-html.tar.bz2
SECTION_END
run_section '8.54 Python-3.14.7' 'Python-3.14.7'

cat > /sources/.section.sh <<'SECTION_END'
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist flit_core
SECTION_END
run_section '8.55 Flit-Core-4.0.2' 'flit_core-4.0.2'

cat > /sources/.section.sh <<'SECTION_END'
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist packaging
SECTION_END
run_section '8.56 Packaging-26.3' 'packaging-26.3'

cat > /sources/.section.sh <<'SECTION_END'
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist wheel
SECTION_END
run_section '8.57 Wheel-0.48.0' 'wheel-0.48.0'

cat > /sources/.section.sh <<'SECTION_END'
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist setuptools
SECTION_END
run_section '8.58 Setuptools-84.0.0' 'setuptools-84.0.0'

cat > /sources/.section.sh <<'SECTION_END'
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist meson
install -vDm644 data/shell-completions/bash/meson /usr/share/bash-completion/completions/meson
install -vDm644 data/shell-completions/zsh/_meson /usr/share/zsh/site-functions/_meson
SECTION_END
run_section '8.59 Meson-1.12.0' 'meson-1.12.0'

cat > /sources/.section.sh <<'SECTION_END'
mkdir -p build
cd       build

meson setup --prefix=/usr ..    \
            --buildtype=release \
            -D manpages=false
ninja
ninja install
SECTION_END
run_section '8.60 Kmod-34.2' 'kmod-34.2'

cat > /sources/.section.sh <<'SECTION_END'
patch -Np1 -i ../coreutils-9.11-i18n-1.patch
autoreconf -fv
automake -af
FORCE_UNSAFE_CONFIGURE=1 ./configure \
            --prefix=/usr
make
groupdel dummy
make install
mv -v /usr/bin/chroot /usr/sbin
mv -v /usr/share/man/man1/chroot.1 /usr/share/man/man8/chroot.8
sed -i 's/"1"/"8"/' /usr/share/man/man8/chroot.8
SECTION_END
run_section '8.61 Coreutils-9.11' 'coreutils-9.11'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr
make
make install
SECTION_END
run_section '8.62 Diffutils-3.12' 'diffutils-3.12'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr --localstatedir=/var/lib/locate
make
make install
SECTION_END
run_section '8.63 Findutils-4.11.0' 'findutils-4.11.0'

cat > /sources/.section.sh <<'SECTION_END'
PAGE=A4 ./configure --prefix=/usr
make -j1
make install
SECTION_END
run_section '8.64 Groff-1.24.1' 'groff-1.24.1'

cat > /sources/.section.sh <<'SECTION_END'
unset {C,CPP,CXX,LD}FLAGS
sed 's/--image-base/--nonexist-linker-option/' -i configure
./configure --prefix=/usr     \
            --sysconfdir=/etc \
            --disable-efiemu  \
            --disable-werror
make
make install
make clean
./configure --prefix=/usr       \
            --sysconfdir=/etc   \
            --target=x86_64     \
            --with-platform=efi \
            --disable-efiemu    \
            --disable-werror
make
make install
make clean
./configure --prefix=/usr       \
            --sysconfdir=/etc   \
            --target=i386       \
            --with-platform=efi \
            --disable-efiemu    \
            --disable-werror
make
make install
SECTION_END
run_section '8.65 GRUB-2.14' 'grub-2.14'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr
make
make install
SECTION_END
run_section '8.66 Gzip-1.14' 'gzip-1.14'

cat > /sources/.section.sh <<'SECTION_END'
sed -i /ARPD/d Makefile
rm -fv man/man8/arpd.8
make NETNS_RUN_DIR=/run/netns
make SBINDIR=/usr/sbin install
install -vDm644 COPYING README* -t /usr/share/doc/iproute2-7.1.0
SECTION_END
run_section '8.67 IPRoute2-7.1.0' 'iproute2-7.1.0'

cat > /sources/.section.sh <<'SECTION_END'
patch -Np1 -i ../kbd-2.10.0-backspace-1.patch
sed -i '/RESIZECONS_PROGS=/s/yes/no/' configure
sed -i 's/resizecons.8 //' docs/man/man8/Makefile.in
./configure --prefix=/usr --disable-vlock
make
make install
cp -R -v docs/doc -T /usr/share/doc/kbd-2.10.0
SECTION_END
run_section '8.68 Kbd-2.10.0' 'kbd-2.10.0'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr
make
make install
SECTION_END
run_section '8.69 Libpipeline-1.5.8' 'libpipeline-1.5.8'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr
make
make install
SECTION_END
run_section '8.70 Make-4.4.1' 'make-4.4.1'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr
make
make install
SECTION_END
run_section '8.71 Patch-2.8' 'patch-2.8'

cat > /sources/.section.sh <<'SECTION_END'
patch -Np1 -i ../tar-1.35-acl_fix-1.patch
FORCE_UNSAFE_CONFIGURE=1  \
./configure --prefix=/usr
make
make install
make -C doc install-html docdir=/usr/share/doc/tar-1.35
SECTION_END
run_section '8.72 Tar-1.35' 'tar-1.35'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr
make
make install
make TEXMF=/usr/share/texmf install-tex
pushd /usr/share/info
  rm -v dir
  for f in *
    do install-info $f dir 2>/dev/null
  done
popd
SECTION_END
run_section '8.73 Texinfo-7.3' 'texinfo-7.3'

cat > /sources/.section.sh <<'SECTION_END'
echo '#define SYS_VIMRC_FILE "/etc/vimrc"' >> src/feature.h
./configure --prefix=/usr
make
make install
ln -sv vim /usr/bin/vi
for L in  /usr/share/man/{,*/}man1/vim.1; do
    ln -sv vim.1 $(dirname $L)/vi.1
done
ln -sv ../vim/vim92/doc /usr/share/doc/vim-9.2.1025
cat > /etc/vimrc << "EOF"
" Begin /etc/vimrc

" Ensure defaults are set before customizing settings, not after
source $VIMRUNTIME/defaults.vim
let skip_defaults_vim=1

set nocompatible
set backspace=2
set mouse=
syntax on
if (&term == "xterm") || (&term == "putty")
  set background=dark
endif

" End /etc/vimrc
EOF

SECTION_END
run_section '8.74 Vim-9.2.1025' 'vim-9.2.1025'

cat > /sources/.section.sh <<'SECTION_END'
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist Markupsafe
SECTION_END
run_section '8.75 MarkupSafe-3.0.3' 'markupsafe-3.0.3'

cat > /sources/.section.sh <<'SECTION_END'
pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps $PWD
pip3 install --no-index --find-links dist Jinja2
SECTION_END
run_section '8.76 Jinja2-3.1.6' 'jinja2-3.1.6'

cat > /sources/.section.sh <<'SECTION_END'
sed -e 's/GROUP="render"/GROUP="video"/' \
    -e 's/GROUP="sgx", //'               \
    -i rules.d/50-udev-default.rules.in
mkdir -p build
cd       build

meson setup ..                \
      --prefix=/usr           \
      --buildtype=release     \
      -D default-dnssec=no    \
      -D firstboot=false      \
      -D install-tests=false  \
      -D ldconfig=false       \
      -D sysusers=false       \
      -D rpmmacrosdir=no      \
      -D homed=disabled       \
      -D man=disabled         \
      -D mode=release         \
      -D pamconfdir=no        \
      -D dev-kvm-mode=0660    \
      -D nobody-group=nogroup \
      -D sysupdate=disabled   \
      -D ukify=disabled       \
      -D docdir=/usr/share/doc/systemd-261.2
ninja
ninja install
tar -xf ../../systemd-man-pages-261.2.tar.xz \
    --no-same-owner --strip-components=1     \
    -C /usr/share/man
systemd-machine-id-setup
systemctl preset-all
SECTION_END
run_section '8.77 Systemd-261.2' 'systemd-261.2'

cat > /sources/.section.sh <<'SECTION_END'
mkdir build
cd    build

meson setup --prefix=/usr --buildtype=release --wrap-mode=nofallback ..
ninja
ninja install
ln -sfv /etc/machine-id /var/lib/dbus
SECTION_END
run_section '8.78 D-Bus-1.16.2' 'dbus-1.16.2'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr                         \
            --docdir=/usr/share/doc/man-db-2.13.1 \
            --sysconfdir=/etc                     \
            --disable-setuid                      \
            --enable-cache-owner=bin              \
            --with-browser=/usr/bin/lynx          \
            --with-vgrind=/usr/bin/vgrind         \
            --with-grap=/usr/bin/grap
make
make install
SECTION_END
run_section '8.79 Man-DB-2.13.1' 'man-db-2.13.1'

cat > /sources/.section.sh <<'SECTION_END'
./configure --prefix=/usr                           \
            --docdir=/usr/share/doc/procps-ng-4.0.7 \
            --disable-static                        \
            --disable-kill                          \
            --enable-watch8bit                      \
            --with-systemd
make
make install
SECTION_END
run_section '8.80 Procps-ng-4.0.7' 'procps-ng-4.0.7'

cat > /sources/.section.sh <<'SECTION_END'
./configure --bindir=/usr/bin     \
            --libdir=/usr/lib     \
            --runstatedir=/run    \
            --sbindir=/usr/sbin   \
            --disable-chfn-chsh   \
            --disable-login       \
            --disable-nologin     \
            --disable-su          \
            --disable-setpriv     \
            --disable-runuser     \
            --disable-pylibmount  \
            --disable-liblastlog2 \
            --disable-static      \
            --without-python      \
            ADJTIME_PATH=/var/lib/hwclock/adjtime \
            --docdir=/usr/share/doc/util-linux-2.42.2
make
bash tests/run.sh --srcdir=$PWD --builddir=$PWD
make install
SECTION_END
run_section '8.81 Util-linux-2.42.2' 'util-linux-2.42.2'

cat > /sources/.section.sh <<'SECTION_END'
mkdir -v build
cd       build
../configure --prefix=/usr       \
             --sysconfdir=/etc   \
             --enable-elf-shlibs \
             --disable-libblkid  \
             --disable-libuuid   \
             --disable-uuidd     \
             --disable-fsck
make
make install
rm -fv /usr/lib/{libcom_err,libe2p,libext2fs,libss}.a
gunzip -v /usr/share/info/libext2fs.info.gz
install-info --dir-file=/usr/share/info/dir /usr/share/info/libext2fs.info
makeinfo -o      doc/com_err.info ../lib/et/com_err.texinfo
install -v -m644 doc/com_err.info /usr/share/info
install-info --dir-file=/usr/share/info/dir /usr/share/info/com_err.info
sed 's/metadata_csum_seed,//' -i /etc/mke2fs.conf
SECTION_END
run_section '8.82 E2fsprogs-1.47.4' 'e2fsprogs-1.47.4'

cat > /sources/.section.sh <<'SECTION_END'
rm -rf /tmp/* || true
find /usr/lib /usr/libexec -name \*.la -delete
find /usr -depth -name $(uname -m)-lfs-linux-gnu\* | xargs rm -rf
userdel -r tester || true
SECTION_END
run_section '8.85 Cleaning Up' ''

cat > /etc/os-release <<'EOT'
NAME="Compaq-Chan! Linux"
ID=compaqchan
PRETTY_NAME="Compaq-Chan! Linux 1.0 (Reddie)"
VERSION_ID="1.0"
VERSION_CODENAME=reddie
EOT
rm -f /sources/.section.sh
echo "Base system ready."
