#!/bin/bash
# Compaq-Chan! Linux - LFS chapter 7, runs INSIDE the chroot
set -euo pipefail
umask 022

mkdir -pv /{boot,home,mnt,opt,srv} /etc/{opt,sysconfig} /lib/firmware /media/{floppy,cdrom}
mkdir -pv /usr/{,local/}{include,src} /usr/lib/locale /usr/local/{bin,lib,sbin}
mkdir -pv /usr/{,local/}share/{color,dict,doc,info,locale,man,misc,terminfo,zoneinfo}
mkdir -pv /usr/{,local/}share/man/man{1..8}
mkdir -pv /var/{cache,local,log,mail,opt,spool} /var/lib/{color,misc,locate}
ln -sfn /run /var/run
ln -sfn /run/lock /var/lock
install -dv -m 0750 /root
install -dv -m 1777 /tmp /var/tmp

ln -sfv /proc/self/mounts /etc/mtab
cat > /etc/hosts <<EOT
127.0.0.1  localhost $(hostname)
::1        localhost
EOT
cat > /etc/passwd <<"EOT"
root:x:0:0:root:/root:/bin/bash
bin:x:1:1:bin:/dev/null:/usr/bin/false
daemon:x:6:6:Daemon User:/dev/null:/usr/bin/false
messagebus:x:18:18:D-Bus Message Daemon User:/run/dbus:/usr/bin/false
systemd-journal-gateway:x:73:73:systemd Journal Gateway:/:/usr/bin/false
systemd-journal-remote:x:74:74:systemd Journal Remote:/:/usr/bin/false
systemd-journal-upload:x:75:75:systemd Journal Upload:/:/usr/bin/false
systemd-network:x:76:76:systemd Network Management:/:/usr/bin/false
systemd-resolve:x:77:77:systemd Resolver:/:/usr/bin/false
systemd-timesync:x:78:78:systemd Time Synchronization:/:/usr/bin/false
systemd-coredump:x:79:79:systemd Core Dumper:/:/usr/bin/false
uuidd:x:80:80:UUID Generation Daemon User:/dev/null:/usr/bin/false
systemd-oom:x:81:81:systemd Out Of Memory Daemon:/:/usr/bin/false
nobody:x:65534:65534:Unprivileged User:/dev/null:/usr/bin/false
tester:x:101:101::/home/tester:/bin/bash
EOT
{
  for g in root:0 bin:1:daemon sys:2 kmem:3 tape:4 tty:5 daemon:6 floppy:7 disk:8 lp:9 \
    dialout:10 audio:11 video:12 utmp:13 clock:14 cdrom:15 adm:16 messagebus:18 \
    systemd-journal:23 input:24 mail:34 kvm:61 systemd-journal-gateway:73 \
    systemd-journal-remote:74 systemd-journal-upload:75 systemd-network:76 \
    systemd-resolve:77 systemd-timesync:78 systemd-coredump:79 uuidd:80 systemd-oom:81 \
    wheel:97 users:999 nogroup:65534 tester:101; do
    IFS=: read -r name id members <<< "$g"
    echo "$name:x:$id:${members:-}"
  done
} > /etc/group
install -o tester -d /home/tester
touch /var/log/{btmp,lastlog,faillog,wtmp}
chgrp -v utmp /var/log/lastlog
chmod -v 664 /var/log/lastlog
chmod -v 600 /var/log/btmp

# unpack PATTERN : extract the matching source tarball and enter it
unpack() {
  cd /sources
  local f=( $1.tar.* )
  local dir=${f[0]%.tar.*}
  echo "== $dir"
  rm -rf "$dir"
  tar -xf "${f[0]}"
  cd "$dir"
}

unpack 'gettext-[0-9]*'
./configure --disable-shared
make
cp -v gettext-tools/src/{msgfmt,msgmerge,xgettext} /usr/bin

unpack 'bison-[0-9]*'
./configure --prefix=/usr --docdir="/usr/share/doc/${PWD##*/}"
make; make install

unpack 'perl-5*'
v=${PWD##*perl-}; v=${v%.*}
sh Configure -des -D prefix=/usr -D vendorprefix=/usr -D useshrplib \
  -D privlib=/usr/lib/perl5/$v/core_perl -D archlib=/usr/lib/perl5/$v/core_perl \
  -D sitelib=/usr/lib/perl5/$v/site_perl -D sitearch=/usr/lib/perl5/$v/site_perl \
  -D vendorlib=/usr/lib/perl5/$v/vendor_perl -D vendorarch=/usr/lib/perl5/$v/vendor_perl
make; make install

# Only newer books ship mpdecimal; then Python wants it (and zlib) first
if compgen -G '/sources/mpdecimal-*.tar.*' > /dev/null; then
  unpack 'zlib-[0-9]*'
  ./configure --prefix=/usr
  make; make install
  unpack 'mpdecimal-[0-9]*'
  ./configure --prefix=/usr --disable-static
  make; make install
fi

unpack 'Python-3*'
./configure --prefix=/usr --enable-shared --without-ensurepip --without-static-libpython
make; make install

unpack 'texinfo-[0-9]*'
./configure --prefix=/usr
make; make install

unpack 'util-linux-[0-9]*'
mkdir -pv /var/lib/hwclock
./configure --libdir=/usr/lib --runstatedir=/run --disable-chfn-chsh \
  --disable-login --disable-nologin --disable-su --disable-setpriv \
  --disable-runuser --disable-pylibmount --disable-static --disable-liblastlog2 \
  --without-python ADJTIME_PATH=/var/lib/hwclock/adjtime \
  --docdir="/usr/share/doc/${PWD##*/}"
make; make install

echo "== Cleanup"
cd /
rm -rf /usr/share/{info,man,doc}/*
find /usr/{lib,libexec} -name '*.la' -delete
rm -rf /tools
echo "Chroot stage ready."
