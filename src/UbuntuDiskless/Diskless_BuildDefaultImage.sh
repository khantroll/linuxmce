#!/bin/bash

## Put a kernel image in there
mkdir -p /tftpboot/default
cd /lib/modules
# Pick the newest installed kernel that has both modules and a kernel image
# (readdir order of /lib/modules is arbitrary and picked an older kernel)
KERNEL=""
for k in $(ls -1 /lib/modules | sort -V -r); do
	if [ -d "/lib/modules/$k" ] && [ -f "/boot/vmlinuz-$k" ]; then
		KERNEL="$k"
		break
	fi
done
if [ -z "$KERNEL" ]; then
	echo "Diskless_BuildDefaultImage.sh: no installed kernel found" >&2
	exit 1
fi
cp /boot/vmlinuz-$KERNEL /tftpboot/default/vmlinuz
chmod a+r /tftpboot/default/vmlinuz
InitramfsStatus=0
if [ "$(lsb_release -c -s 2>/dev/null)" = "noble" ]; then
	# Ubuntu 24.04 mkinitramfs requires an explicit compression setting, and the
	# custom interactor configuration does not define COMPRESS.
	mkinitramfs -d /etc/initramfs-tools-interactor/ -c gzip -o /tftpboot/default/initrd "$KERNEL" || InitramfsStatus=$?
else
	mkinitramfs -d /etc/initramfs-tools-interactor/ -o /tftpboot/default/initrd $KERNEL || InitramfsStatus=$?
fi
if [ "$InitramfsStatus" -ne 0 ] || [ ! -s /tftpboot/default/initrd ]; then
	echo "Diskless_BuildDefaultImage.sh: failed to build PXE initramfs" >&2
	# Allow the next Core boot to detect the incomplete build and retry.
	rm -f /tftpboot/pxelinux.cfg/default
	exit 1
fi

## Setup the debfault boot file
mkdir -p /tftpboot/pxelinux.cfg
echo "
DEFAULT Pluto
LABEL Pluto
KERNEL default/vmlinuz
APPEND root=/dev/nfs acpi=off vga=normal initrd=default/initrd ramdisk_size=10240 rw ip=dhcp apicpmtimer
IPAPPEND 2
" > /tftpboot/pxelinux.cfg/default

# The installer runs with umask 027; the TFTP server must be able to read these
chmod 755 /tftpboot /tftpboot/default /tftpboot/pxelinux.cfg
chmod 644 /tftpboot/default/vmlinuz /tftpboot/default/initrd /tftpboot/pxelinux.cfg/default
