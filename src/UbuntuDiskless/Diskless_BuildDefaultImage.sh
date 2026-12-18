#!/bin/bash

## Put a kernel image in there
mkdir -p /tftpboot/default
cd /lib/modules
KERNEL=`find * -type d |head -1`             
cp /boot/vmlinuz-$KERNEL /tftpboot/default/vmlinuz
chmod a+r /tftpboot/default/vmlinuz
mkinitramfs -d /etc/initramfs-tools-interactor/ -o /tftpboot/default/initrd $KERNEL

## Setup the debfault boot file
mkdir -p /tftpboot/pxelinux.cfg
echo "
DEFAULT Pluto
LABEL Pluto
KERNEL default/vmlinuz
APPEND root=/dev/nfs acpi=off vga=normal initrd=default/initrd ramdisk_size=10240 rw ip=all apicpmtimer
" > /tftpboot/pxelinux.cfg/default

# The installer runs with umask 027; the TFTP server must be able to read these
chmod 755 /tftpboot /tftpboot/default /tftpboot/pxelinux.cfg
chmod 644 /tftpboot/default/vmlinuz /tftpboot/default/initrd /tftpboot/pxelinux.cfg/default
