# Reproducing the LinuxMCE 14.04 i386 build

This is the sequence that produced the 14.04 packages, repository and ISOs on the build VM LMCE-build-1404 (December 2026), written as steps for a fresh machine. Paths match the toolkit defaults (`/var/lmce-build`). Run the build stages as root, as on the build VM. Log items refer to the Revival Log.

Not yet tried end to end on a second machine: treat this as the recorded procedure, not a tested script. The one known gap is the build databases (step 4).

## 0. Build host

- Ubuntu 14.04.6 server **i386**, from `ubuntu-14.04.6-server-i386.iso` (sha256 `c3b0e016e77e6bcfc608ab3e3d2aa33367fc83e3bf645014ecf36689fe330b80`, matches Ubuntu's SHA256SUMS).
- The build VM had 4 GB RAM, 2 CPUs and a 36 GB root filesystem (22 GB used at the end, including all outputs).
- Packages come from archive.ubuntu.com (trusty, trusty-updates, universe). `build-env/build-host-packages.tsv` is the full `dpkg-query` list from the build VM after the build (2,014 packages, including locally built replacement debs such as ola and hupnp).

## 1. Source tree

```
git clone --branch revival-1404 --single-branch --depth 1 https://github.com/khantroll/linuxmce.git /var/lmce-build/svn/trunk
cd /var/lmce-build/svn/trunk && mkdir -p src/lib src/bin   # git keeps no empty dirs; pluto_main's Makefile needs src/lib
```

The original build used `git archive` of ad6fca0e0c (no .git) with the fixes applied as patches; this branch has them committed. The `svn` revision is faked as 30000 (step 2).

`extra/` assets: the 2016 tree predates upstream moving `extra/{sample_media,avwizard-sounds,video-wizard-videos,graphics}` into the `linuxmce/assets` submodule. Fetch https://github.com/linuxmce/assets at `6c8c3fb018325001a4cb79b86c58ee531cef37c3` (plus the Git LFS object for `video-wizard-videos/home/videowiz/final.mpg`) and place the four folders under `extra/` (items 68, 70).

## 2. Toolkit setup

```
ln -s /var/lmce-build/svn/trunk/src/Ubuntu_Helpers_NoHardcode /usr/local/lmce-build
ln -s /var/lmce-build/svn/trunk/src/Ubuntu_Helpers_NoHardcode/conf-files/trusty-i386 /etc/lmce-build
cp revival/1404/build-env/builder.custom.conf /etc/lmce-build/
install -m 755 revival/1404/build-env/svn-info-shim.sh /usr/local/bin/svn
```

Make the links by hand: `install.sh` built the `/etc/lmce-build` target with a trailing newline. `builder.custom.conf` selects local sqlCVS and build DB, no DVD builds, fake win32 binaries and 2 make jobs. The `svn` shim answers only `svn info` (revision 30000) because svn.linuxmce.org is gone.

## 3. Build dependencies

1. Install `/etc/lmce-build/build-packages` (1,244 packages), except `dvb-s2api-liplianin-headers` and `libeibclient-dev`, which the toolkit builds.
2. Install the replacement packages' own build dependencies: check every `debian/control` with `dpkg-checkbuilddeps`. About 210 extra packages were needed (cmake, default-jdk, texlive-latex-extra, dh-systemd, libsystemd-daemon-dev, libva-dev, libpq-dev, libqt4-opengl-dev, libqtwebkit-dev, libvorbis-dev and others). Item 64.
3. Additional packages found during the build: `gcc-4.6` (ruby1.8), `libsoxr-dev` (squeezelite), `gsoap libgsoap-dev libssl-dev libcurl4-openssl-dev` (Advanced_IP_Camera), `libjsoncpp-dev libjsoncpp0` (Weather), `libgstreamer0.10-dev libgstreamer-plugins-base0.10-dev libdc1394-22-dev libdbus-c++-dev`, `libsdl2-dev libsdl2-image-dev libsdl2-ttf-dev libts-dev libxkbcommon-dev`, `libqt5opengl5-dev` (qOrbiter), and `asterisk equivs` (chan-sccp-b, Android placeholder). Items 65-73, 86.
4. Remove Ubuntu's `libhupnp1 libhupnp-dev libqtsolutions-soap-2.7-1` before installing the locally built libhupnp-core debs (file conflicts). Item 67.

## 4. Build databases (private archive)

MakeRelease needs the local sqlCVS databases. The cleaned databases (main_sqlcvs_utf8, main_sqlcvs_ubuntu, pluto_main_build, pluto_media, pluto_security, pluto_telecom, lmce_game; dumped 2026-12-15 after the item 78/81 changes) are in Jeffrey's private Google Drive folder "LinuxMCE Revival" as the encrypted archive `lmce-1404-build-dbs-20261215.tar.gpg` (gpg symmetric AES256; sha256 `e75d211f4cd69a81052aaabaeb07049563df89666ac1065feb226b4d025bc114`). Ask Jeffrey for access. Restore each with `zcat <db>.sql.gz | mysql`. myth_sqlcvs still exists on the build VM but is empty (0 tables, as it has been since the seed; item 137), so the myth_sqlcvs dump step in `import-databases.sh` succeeds and needs no change; what is lost is the myth repository data from schema.linuxmce.org, which item 78 replaced by shipping `pluto_myth-Picture.sql`. See `build-db-changes.md`: they were reconstructed from a 10.04 seed (branch `sys3-revival-1004`, `sys3-revival/upgrade/sqlcvs-delta/`), then had the house data removed and the MythTV row changed. They are not in git. Without an export of the cleaned databases from LMCE-build-1404, this step cannot be reproduced from the checkout alone.

## 5. Toolkit stages (as root)

```
/usr/local/lmce-build/build-scripts/build-makerelease.sh     # MakeRelease, sqlCVS, pluto_main (about 23 min)
/usr/local/lmce-build/build-scripts/import-databases.sh      # builds pluto_main_build
/usr/local/lmce-build/build-scripts/import-win32bins.sh      # 0-byte phone/Windows stand-ins (package-exclusions.md)
cache_replacements=yes /usr/local/lmce-build/build-scripts/build-replacements.sh   # third-party packages, several hours
```

`cache_replacements=yes` skips packages already built when you restart after a failure. chan-sccp-b is now part of build-replacements.sh (I5). Then build the Android placeholder and add it to the replacements:

```
equivs-build revival/1404/build-env/lmce-qorbiter-android.ctl && cp lmce-qorbiter-android_*_all.deb /var/lmce-build/replacements/
```

Then:

```
/usr/local/lmce-build/build-scripts/build-maindebs.sh        # MakeRelease -a -R 30000 ... ; 163 debs in /var/lmce-build/out/tmp (76 min for the final run)
/usr/local/lmce-build/build-scripts/get-closed-source-debs.sh # no-op: closed_source_debs_url is empty
/usr/local/lmce-build/build-scripts/create-repo.sh            # /var/www: flat repo, 297 debs with chan-sccp-b and the placeholder
```

build-maindebs.sh wipes its output and MakeRelease rebuilds every package on each run; there is no resume.

### Sound driver package

`snd-intel8x0-fix/build-deb.sh HEADERS_ROOT OUTPUT_DIR` builds `lmce-snd-intel8x0-fix`, the Intel AC'97 driver with a kernel panic fixed, for the core's kernel (4.4.0-148) and the media directors' kernel (3.16.0-77). See its README. Copy the result to `/var/www` before building the repository. `mce-install.sh` and `Diskless_CreateTBZ.sh` install it.

## 6. Signed repository

Create your own signing key in `/var/lmce-build/signing/gnupg` and export the public key as `/var/lmce-build/signing/linuxmce-revival-archive.{asc,gpg}`. The revival's key is fingerprint `57CA C114 A9B9 C373 436D 5577 DB74 7AB0 4C2F 13CB`; its public half is `build-env/linuxmce-revival-archive.asc`. The private key is not in git. Edit `KEY=` in the script if you use your own key.

`scripts/build-repo-1404.sh` rebuilds `lmce-install-scripts` (+fix1404r4: I2, I4, I6) and `pluto-boot-scripts` (+fix1404: I3) from the `/var/www` debs, then writes and signs `/var/lmce-build/repo/1404` (pool/main, dists/trusty). As used, it copies the original files from the tree and applies the diffs from `/var/lmce-build/repo-tools/`. **On this branch the tree already contains those fixes**, so skip its patch loop (the diffs would be reported as already applied). `scripts/test-repo-1404.sh` checks the repo with and without the key in a sandboxed apt.

## 7. ISOs

- `lmce-repo-1404.iso`: genisoimage of `lmce-repo/` (the signed repo) and `installer/` (item 102). The exact command line was not recorded: unverified.
- `lmce-install-1404.iso`: `scripts/build-install-iso-1404.sh` remasters the stock 14.04.6 server ISO with the repo (without `dists/`, which broke apt-cdrom), a preseed, and an rc.local hook that runs the LinuxMCE installer after the base install. It takes the installer from `/var/lmce-build/iso-stage/installer/mce-install.sh`; copy `src/new-installer/mce-install.sh` there first. **It erases the target disk.** The install user's password is generated at build time into `/var/lmce-build/iso-work/lmce-user.pw` and is not stored in git.
- `repo-1404.tgz`: tarball of `/var/lmce-build/repo/1404`, used to publish the hosted repo (item 105).

### Installing without internet (19 December 2026)

The ISO also carries the Ubuntu packages that the core, a media director and the add-on device packages (MythTV, players, disc drive) need, so the core installs with no internet connection. `scripts/install-iso-bundled-packages.txt` lists them. Put the `.deb` files in `/var/lmce-build/md-deps`, `core-deps`, `addon-debs` and `kde-debs` before running the script.

`kde-debs` (20 December 2026, item 157) holds the 224 packages of the minimal KDE desktop (`kde-plasma-desktop` and its dependencies, listed with versions in `scripts/kde-desktop-packages.txt`; fetch them with `apt-get download`). `mce-install.sh` installs it so the Orbiter's "KDE desktop" button no longer shows a black screen.

Known limit: the media director image is made with debootstrap, which still needs `archive.ubuntu.com`. On a core without internet, that build fails and has to be run again once there is a connection.

Note: the shipped ISO's `mce-install.sh` is I1+I7. The tree on this branch also has I9 (hosted-repo fallback), and I8/I8b, which are not in any built artifact.

## Artifacts from the December 2026 build

Not committed (too large). On LMCE-build-1404 in `/var/lmce-build/`; copies on Xenos and in Google Drive (`LinuxMCE Revival/SYS-3 fixes`, per item 108).

| File | Bytes | sha256 |
|---|---|---|
| lmce-install-1404.iso | 1,750,126,592 | `b5f862a182d8a4fe74326b5f9a73d9f4e20f153cb30247423470c59f96612739` |
| lmce-install-1404-20261220j.iso (offline install) | 2,277,767,168 | `5f5e62c0259423413396ea651bb1b862e88c3e3af821a6cefd430aee2541d517` |
| lmce-install-1404-20261220k.iso (offline install, KDE desktop, wizard fallback) | 2,381,074,432 | `9774bc3c5578a9ed05bfec4752635942c12e9e8b453227006aef4057f65c184a` |
| lmce-repo-1404.iso | 1,109,995,520 | `df280d9bd0f9239ad4dddbbda4cd0430a0e99d0b29b199891282f2feacc59e44` |
| repo-1404.tgz | 1,108,912,105 | `b0d14082811df44975e9dffbecb8b3509e7948ff4c91cbd4d6c58cecf5d937d8` |
| ubuntu-14.04.6-server-i386.iso (input) | 638,582,784 | `c3b0e016e77e6bcfc608ab3e3d2aa33367fc83e3bf645014ecf36689fe330b80` |

Checksums recomputed on the build VM on 2026-12-15 and match the Revival Log (items 102 and 107). Item 102 gives the repo ISO's size as 1,109,954,560 bytes; the file is 1,109,995,520 bytes with the logged sha256, so the logged size looks like a typo.

Repository: 297 packages, version 2.0.0.47.26121030000 (i386), with `lmce-install-scripts_2.0.0.47.26121030000+fix1404r4_i386.deb` and `pluto-boot-scripts_2.0.0.47.26121030000+fix1404_i386.deb` replacing the stock builds. Hosted at `https://repo.nedragaardkeep.quest/site/1404`. `mce-install.sh` downloads it with wget, checks the signature and installs from the local copy. A direct `deb https://...` line does not work on a stock 14.04: its apt (GnuTLS 2.12) has no AES-GCM ciphers and the server accepts nothing older, so the TLS handshake fails.

Update of 20 December 2026: the hosted repository has 298 packages, version 2.0.0.47.26121730000, with `lmce-diskless-tools` .3, `lmce-install-scripts` .2, `pluto-boot-scripts` .5 and `pluto-mythtv-plugin` .1 rebuilt from the fixed sources, plus `lmce-snd-intel8x0-fix` 1.0-2.

Update of 21 December 2026: `lmce-diskless-tools` is now .4 and `pluto-avwizard` .1 (item 157); still 298 packages. The Ubuntu packages on the ISO, including the KDE desktop, are not in the hosted repository: an online install gets them from `archive.ubuntu.com`.
