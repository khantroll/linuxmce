set -e
B=/var/lmce-build; W=$B/iso-work; sudo rm -rf $W; mkdir -p $W/tree $W/mnt
sudo mount -o loop,ro $B/iso-base/ubuntu-14.04.6-server-i386.iso $W/mnt
cp -a $W/mnt/. $W/tree/ ; sudo umount $W/mnt
chmod -R u+w $W/tree
cd $W/tree
# payload
cp -aL $B/repo/1404 lmce-repo
# the installer builds its own flat index; a dists/ folder here makes the base installer apt-cdrom scan fail on the signed Release
rm -rf lmce-repo/dists
# MD dependencies from Ubuntu, so a media director can install without internet (log item 153)
cp $B/md-deps/*.deb lmce-repo/pool/main/
# Ubuntu packages the core pulls in, so the core installs without internet too
cp -ln $B/core-deps/*.deb lmce-repo/pool/main/
# and what the add-on device packages (MythTV, disc drive, VLC, ...) need from Ubuntu
cp -ln $B/addon-debs/*.deb lmce-repo/pool/main/
cp -ln $B/kde-debs/*.deb lmce-repo/pool/main/
# ready-made index: first boot needs dpkg-dev from here before it can build its own
(cd lmce-repo && dpkg-scanpackages -m pool/main /dev/null > Packages 2>/dev/null && gzip -9c Packages > Packages.gz)
mkdir -p installer; cp $B/iso-stage/installer/mce-install.sh installer/
cat > installer/lmce-firstboot.sh <<'X'
#!/bin/bash
# LinuxMCE 14.04 revival: one-shot, started from rc.local after the base Ubuntu install.
[[ -f /root/installer/.pending ]] || exit 0
rm -f /root/installer/.pending
cp -a /etc/apt/sources.list /root/sources.list.orig
export LMCE_MEDIA_REPO=/var/lmce-repo
# use the packages from the disc until mce-install.sh has set up its own deb-cache
[[ -f /var/lmce-repo/Packages ]] && sed -i '1ideb [trusted=yes] file:/var/lmce-repo ./' /etc/apt/sources.list
bash /root/installer/mce-install.sh > /var/log/mce-install-media.log 2>&1
sed -i '/file:\/var\/lmce-repo /d' /etc/apt/sources.list /etc/apt/sources.list.pbackup
X
cat > installer/rc.local <<'X'
#!/bin/sh
[ -f /root/installer/.pending ] && (setsid nohup /root/installer/lmce-firstboot.sh >/dev/null 2>&1 </dev/null &)
exit 0
X
PW=$(head -c 12 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 14)
umask 077; echo "$PW" > $W/lmce-user.pw; umask 022
HASH=$(openssl passwd -1 "$PW")
cat > preseed/lmce.seed <<X
d-i debian-installer/locale string en_US.UTF-8
d-i console-setup/ask_detect boolean false
d-i keyboard-configuration/layoutcode string us
d-i netcfg/choose_interface select auto
d-i netcfg/get_hostname string dcerouter
d-i netcfg/get_domain string localdomain
d-i netcfg/no_default_route boolean true
d-i netcfg/get_nameservers string
d-i netcfg/dhcp_failed note
d-i netcfg/dhcp_options select Do not configure the network at this time
d-i mirror/country string manual
d-i mirror/http/hostname string archive.ubuntu.com
d-i mirror/http/directory string /ubuntu
d-i mirror/http/proxy string
d-i base-installer/kernel/image string linux-generic-lts-xenial
d-i clock-setup/utc boolean true
d-i time/zone string America/Chicago
d-i partman/early_command string wget -q -O /dev/null http://archive.ubuntu.com/ubuntu/dists/trusty/Release || debconf-set apt-setup/use_mirror false
d-i partman-auto/method string regular
d-i partman-auto/choose_recipe select atomic
d-i partman/confirm_write_new_label boolean true
d-i partman/choose_partition select finish
d-i partman/confirm boolean true
d-i partman/confirm_nooverwrite boolean true
d-i passwd/user-fullname string LinuxMCE test
d-i passwd/username string lmcetest
d-i passwd/user-password-crypted password $HASH
d-i user-setup/allow-password-weak boolean true
d-i user-setup/encrypt-home boolean false
d-i pkgsel/update-policy select none
d-i pkgsel/include string openssh-server
tasksel tasksel/first multiselect
d-i grub-installer/only_debian boolean true
d-i finish-install/reboot_in_progress note
d-i preseed/late_command string cp -a /cdrom/lmce-repo /target/var/lmce-repo; mkdir -p /target/root/installer; cp /cdrom/installer/mce-install.sh /cdrom/installer/lmce-firstboot.sh /target/root/installer/; chmod 755 /target/root/installer/*; touch /target/root/installer/.pending; cp /cdrom/installer/rc.local /target/etc/rc.local; chmod 755 /target/etc/rc.local; grep -q '^deb http://archive.ubuntu.com' /target/etc/apt/sources.list || printf 'deb http://archive.ubuntu.com/ubuntu trusty main restricted universe multiverse\ndeb http://archive.ubuntu.com/ubuntu trusty-updates main restricted universe multiverse\n' >> /target/etc/apt/sources.list
X
# boot menu: LinuxMCE entry first
cat > isolinux/txt.cfg.new <<'X'
default lmce
label lmce
  menu label ^LinuxMCE 14.04 unattended install (ERASES THE DISK)
  kernel /install/vmlinuz
  append file=/cdrom/preseed/lmce.seed auto=true priority=critical vga=788 initrd=/install/initrd.gz quiet ---
X
sed 's/^default install/#default install/' isolinux/txt.cfg >> isolinux/txt.cfg.new
mv isolinux/txt.cfg.new isolinux/txt.cfg
sed -i 's/^timeout .*/timeout 100/' isolinux/isolinux.cfg 2>/dev/null || true
sed -i 's/^\(prompt\) .*/\1 1/' isolinux/isolinux.cfg 2>/dev/null || true
rm -f md5sum.txt
cd $W
genisoimage -quiet -r -J -V "LMCE_1404_I386" -b isolinux/isolinux.bin -c isolinux/boot.cat -no-emul-boot -boot-load-size 4 -boot-info-table -o $B/lmce-install-1404.iso tree
ls -la $B/lmce-install-1404.iso; sha256sum $B/lmce-install-1404.iso
grep -n "default\|timeout\|prompt" $W/tree/isolinux/isolinux.cfg | head
