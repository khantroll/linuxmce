#!/bin/bash
# Build lmce-snd-intel8x0-fix: Ubuntu's snd-intel8x0 driver plus intel8x0-close-race.patch,
# for the core's kernel (4.4.0-148) and the media directors' kernel (3.16.0-77).
# usage: build-deb.sh HEADERS_ROOT OUTPUT_DIR   (32-bit trusty host, gcc 4.8; HEADERS_ROOT holds the
#        unpacked linux-headers-<version> packages of both kernels, i.e. linux-headers-4.4.0-148-generic/ ...)
set -e; umask 022
H=$1; OUT=$2; S=$(cd "$(dirname "$0")" && pwd); V=1.0-2; P=lmce-snd-intel8x0-fix
KERNELS="4.4.0-148-generic 3.16.0-77-generic"
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
D=$W/d; mkdir -p $D/DEBIAN $D/usr/share/$P $D/usr/share/doc/$P
for K in $KERNELS; do
	mkdir $W/$K; cp $S/intel8x0-$K.c $W/$K/intel8x0.c
	printf 'obj-m := snd-intel8x0.o\nsnd-intel8x0-objs := intel8x0.o\n' > $W/$K/Makefile
	make -C $H/linux-headers-$K M=$W/$K modules
	strip --strip-debug $W/$K/snd-intel8x0.ko
	modinfo -F vermagic $W/$K/snd-intel8x0.ko | grep "^$K "
	install -D -m 644 $W/$K/snd-intel8x0.ko $D/usr/share/$P/$K/snd-intel8x0.ko
	install -m 644 $S/intel8x0-$K.c $D/usr/share/doc/$P/
done
install -m 644 $S/intel8x0-close-race.patch $S/build-deb.sh $D/usr/share/doc/$P/
cat > $D/usr/share/doc/$P/copyright <<'C'
snd-intel8x0: ALSA driver for Intel ICH (i8x0) chipsets
Copyright (c) 2000 Jaroslav Kysela <perex@perex.cz>
Source: sound/pci/intel8x0.c of Ubuntu linux-lts-xenial 4.4.0-148.174~14.04.1 and
linux-lts-utopic 3.16.0-77.99~14.04.1, each modified by intel8x0-close-race.patch.
The complete source and build script are in this directory.
License: GPL-2+, see /usr/share/common-licenses/GPL-2
C
cat > $D/DEBIAN/control <<C
Package: $P
Version: $V
Architecture: i386
Maintainer: LinuxMCE revival <khantroll@users.noreply.github.com>
Section: kernel
Priority: optional
Depends: kmod, debianutils
Description: Intel AC'97 sound driver without the stream-close crash
 Ubuntu's snd-intel8x0 driver can panic the whole machine when a sound stream
 is closed while its interrupt is being handled on another CPU. This package
 installs the same driver with that race fixed, for these kernels:
 $KERNELS
 Other kernel versions are left alone. The running driver is replaced at once
 when no sound stream or mixer is open, otherwise at the next start-up.
C
cat > $D/DEBIAN/postinst <<C
#!/bin/sh
set -e
if [ "\$1" = configure ]; then
	for K in $KERNELS; do
		[ -d /lib/modules/\$K/kernel ] || continue
		mkdir -p /lib/modules/\$K/updates
		cp /usr/share/$P/\$K/snd-intel8x0.ko /lib/modules/\$K/updates/snd-intel8x0.ko
		depmod -a \$K
	done
	# Swap the running driver too, so the next shutdown is already safe. Never from a chroot
	# (a media director image shares the core's kernel); fails harmlessly while sound is in use.
	rc=0; ischroot || rc=\$?
	if [ \$rc = 1 ] && [ -d /sys/module/snd_intel8x0 ] && [ -e /lib/modules/\$(uname -r)/updates/snd-intel8x0.ko ]; then
		M=\$(mktemp); alsactl -f \$M store 2>/dev/null || :
		modprobe -r snd-intel8x0 2>/dev/null || echo "$P: sound is in use, the fixed driver loads at the next start-up"
		modprobe snd-intel8x0 || :
		udevadm settle --timeout=10 || :
		alsactl -f \$M restore 2>/dev/null || :
		rm -f \$M
	fi
fi
exit 0
C
cat > $D/DEBIAN/postrm <<C
#!/bin/sh
set -e
case "\$1" in remove|purge)
	for K in $KERNELS; do
		[ -e /lib/modules/\$K/updates/snd-intel8x0.ko ] || continue
		rm -f /lib/modules/\$K/updates/snd-intel8x0.ko
		[ ! -d /lib/modules/\$K/kernel ] || depmod -a \$K
	done ;;
esac
exit 0
C
chmod 755 $D/DEBIAN/postinst $D/DEBIAN/postrm
(cd $D; find usr -type f | sort | xargs md5sum > DEBIAN/md5sums)
fakeroot sh -c "chown -R root: $D; dpkg-deb -b $D $OUT/${P}_${V}_i386.deb"
