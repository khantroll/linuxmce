#!/bin/bash
# Rebuild the signed LinuxMCE 14.04 (trusty i386) apt repository from /var/www + installer fixes.
# Output: /var/lmce-build/repo/1404 (pool/main, dists/trusty). Revival Log items 100-101.
set -e
T=/var/lmce-build/repo-tools; W=/var/lmce-build/repo-work; OUT=/var/lmce-build/repo/1404
V=2.0.0.47.26121030000; S=/var/lmce-build/svn/trunk/src
G=/var/lmce-build/signing/gnupg; KEY=57CAC114A9B9C373436D5577DB747AB04C2F13CB
rm -rf $W; mkdir -p $W; cd $W
for f in install-helpers/install-common.sh install-helpers/install-core.sh BootScripts/Network_Parameters.sh ConfirmDependencies_Script_Offline/ConfirmDependencies_Debian.sh; do
  mkdir -p src/$(dirname $f); cp $S/$f src/$f; done
for d in install-common install-core Network_Parameters ConfirmDependencies_Debian; do patch -p1 --no-backup-if-mismatch < $T/$d.sh.diff; done
dpkg-deb -R /var/www/lmce-install-scripts_${V}_i386.deb lis
dpkg-deb -R /var/www/pluto-boot-scripts_${V}_i386.deb pbs
for f in install-common.sh install-core.sh; do cp src/install-helpers/$f lis/usr/pluto/install/$f; done
cp src/ConfirmDependencies_Script_Offline/ConfirmDependencies_Debian.sh lis/usr/pluto/install/; chmod 755 lis/usr/pluto/install/ConfirmDependencies_Debian.sh
cp src/BootScripts/Network_Parameters.sh pbs/usr/pluto/bin/Network_Parameters.sh
sed -i "s/^Version: .*/Version: ${V}+fix1404r4/" lis/DEBIAN/control
sed -i "s/^Version: .*/Version: ${V}+fix1404/" pbs/DEBIAN/control
for p in lis pbs; do ( cd $p; find . -type f ! -path './DEBIAN/*' -printf '%P\0' | sort -z | xargs -0 md5sum > DEBIAN/md5sums ); done
fakeroot dpkg-deb -b lis lmce-install-scripts_${V}+fix1404r4_i386.deb >/dev/null
fakeroot dpkg-deb -b pbs pluto-boot-scripts_${V}+fix1404_i386.deb >/dev/null
if [ -f $T/ref-lmce-install-scripts-r4.deb ]; then
  mkdir -p cmp/new cmp/ref; dpkg-deb -x lmce-install-scripts_${V}+fix1404r4_i386.deb cmp/new; dpkg-deb -x $T/ref-lmce-install-scripts-r4.deb cmp/ref
  diff -r cmp/new cmp/ref && echo "lmce-install-scripts matches tested r4"; fi
rm -rf $OUT.new; mkdir -p $OUT.new/pool/main $OUT.new/dists/trusty/main/binary-i386
for d in /var/www/*.deb; do case $(basename $d) in lmce-install-scripts_${V}_*|pluto-boot-scripts_${V}_*) ;; *) cp -l $d $OUT.new/pool/main/ 2>/dev/null || cp $d $OUT.new/pool/main/;; esac; done
cp lmce-install-scripts_${V}+fix1404r4_i386.deb pluto-boot-scripts_${V}+fix1404_i386.deb $OUT.new/pool/main/
cd $OUT.new
apt-ftparchive packages pool/main > dists/trusty/main/binary-i386/Packages 2>/dev/null
gzip -9c dists/trusty/main/binary-i386/Packages > dists/trusty/main/binary-i386/Packages.gz
bzip2 -9c dists/trusty/main/binary-i386/Packages > dists/trusty/main/binary-i386/Packages.bz2
apt-ftparchive -o APT::FTPArchive::Release::Origin=LinuxMCE-revival -o APT::FTPArchive::Release::Label=LinuxMCE-revival \
  -o APT::FTPArchive::Release::Suite=trusty -o APT::FTPArchive::Release::Codename=trusty \
  -o APT::FTPArchive::Release::Architectures=i386 -o APT::FTPArchive::Release::Components=main \
  -o "APT::FTPArchive::Release::Description=LinuxMCE revival packages for Ubuntu 14.04" release dists/trusty > /tmp/Release.$$
mv /tmp/Release.$$ dists/trusty/Release
gpg --homedir $G --batch --digest-algo SHA256 -u $KEY -abs -o dists/trusty/Release.gpg dists/trusty/Release
gpg --homedir $G --batch --digest-algo SHA256 -u $KEY --clearsign -o dists/trusty/InRelease dists/trusty/Release
cp /var/lmce-build/signing/linuxmce-revival-archive.gpg /var/lmce-build/signing/linuxmce-revival-archive.asc .
chmod -R a+rX .
cd /; rm -rf $OUT.old; [ -d $OUT ] && mv $OUT $OUT.old; mv $OUT.new $OUT; rm -rf $OUT.old
echo "debs: $(ls $OUT/pool/main/*.deb | wc -l)  packages: $(grep -c ^Package: $OUT/dists/trusty/main/binary-i386/Packages)  size: $(du -sh $OUT | cut -f1)"
gpg --homedir $G --verify $OUT/dists/trusty/InRelease 2>&1 | grep -i 'good sig'
