> Written by the Engineer bot on 2026-12-08 (assignment cdc857a1), reviewed by Systems Admin. Saved verbatim apart from removing the fork owner name.

# Plan: building trusty-i386 LinuxMCE packages from source (commit ad6fca0e0c)

Source checked: `linuxmce/linuxmce` at `ad6fca0e0c6af2bb744ad32dca2798deb0a7db93` (2016-02-13 23:15 UTC).
All file paths below are identical on current `master` as of 2026-12-08 (`git diff --stat` between the
two commits for `src/Ubuntu_Helpers_NoHardcode`, `src/install-helpers`, `src/lmce-upgrade` is empty) — the
build toolkit has not changed since 2016, so paths are unambiguous either way.

Live check today (2026-12-08) of the hostnames the build system touches, by direct HTTP request:

| Host | Result |
|---|---|
| `deb.linuxmce.org` | Resolves, HTTP 200 on `/` but it's a bare **stock nginx welcome page** — no repo behind it. `/ubuntu/dists/trusty/Release` → 404. Confirmed dead. |
| `download.linuxmce.org` | Same: resolves, stock nginx welcome page, nothing served. Dead for our purposes. |
| `schema.linuxmce.org` | Resolves, Apache/2.4.62 answers but returns 403 Forbidden on `/`. The box is up but the sqlCVS web/DB service we'd need is not reachable from here. Treat as dead until proven otherwise. |
| `svn.linuxmce.org` | No response (connection failure) over HTTP or HTTPS. Dead. |
| `rsync.linuxmce.org` | No response. Dead. |
| `git.linuxmce.org` | No response (matches earlier research). Dead — also breaks the `external/logitechmediaserver-deb` git submodule, which points at `https://git.linuxmce.org/linuxmce/logitechmediaserver-deb.git` (`.gitmodules`). |

Conclusion: **every LinuxMCE-operated server the build system wants is unusable.** The build must run
entirely from local substitutes. This is a materially larger effort than "run build.sh," because the
toolkit was never designed to build from a git checkout at all — see §1.

---

## 1. What a trusty i386 build VM needs

**Base OS:** Ubuntu 14.04 (trusty) i386 — NOT Kubuntu live-DVD base, a plain server/minimal install is
fine since this is a build host, not an LMCE core. Use `old-releases.ubuntu.com` as the archive mirror
(trusty is past EOL and off `archive.ubuntu.com`); edit `/etc/apt/sources.list` to point `trusty`,
`trusty-updates`, `trusty-security` at `http://old-releases.ubuntu.com/ubuntu/` before any `apt-get update`.

**Why i386 and not amd64 emulated:** `build-replacements.sh` and several `dpkg-buildpackage` invocations
assume a native i386 root (dpkg `--print-architecture` must report `i386`, not amd64+multiarch). Build the
VM as a true i386 guest.

**VirtualBox VM specs:**
- 2 vCPUs minimum, 4 if available (`builder.conf:3` sets `NUM_CORES=4` for parallel compiles — give it what you can)
- 4 GB RAM minimum (KDE4 dev stack + MythTV + multiple C++ compiles; 2 GB will swap-thrash)
- 40 GB disk — `build_dir=/var/lmce-build` holds SVN-equivalent source, MakeRelease output, replacement
  debs, and a local apt mirror (`local_mirror_dir=/var/www`) all at once; KDE4 dev packages alone are several GB
- Network: NAT or bridged, outbound internet needed for `old-releases.ubuntu.com` only (nothing LinuxMCE-hosted works)
- No DVD/GUI needed; build is scriptable over SSH

**Toolkit install steps** (`Ubuntu_Helpers_NoHardcode/install.sh`):
1. Clone the revival fork (branch `sys3-revival-1004`) or upstream `linuxmce/linuxmce` at `ad6fca0e0c` onto the VM
2. Run `src/Ubuntu_Helpers_NoHardcode/install.sh` — symlinks `/etc/lmce-build` → `conf-files/trusty-i386/`
   and `/usr/local/lmce-build` → the toolkit checkout, generates an SSH key
3. Create `/etc/lmce-build/builder.custom.conf` (loaded last, overrides anything in `builder.conf`/`ubuntu.conf`)
   — this is where every workaround in §2 gets wired in, rather than editing the repo's own conf files
4. Run `prepare.sh` → `install-build-pkgs.sh` installs **238 packages** from
   `conf-files/trusty-i386/build-packages` (full KDE4 dev stack, Qt4/Qt5 dev, libav*-dev, mysql-client/server,
   kernel-package, linux-source, linux-headers-generic, ruby2.0-dev, openjdk-6-jdk, protobuf, subversion,
   cvs, debootstrap, dpkg-dev, squashfs-tools, etc.), then unpacks the kernel source tarball
   (`install-build-pkgs.sh:18-19`)

**Packages to watch for on old-releases (may be gone even there):**
- `openjdk-6-jdk` (`build-packages:215`) — EOL years before trusty itself; check availability, may need a
  PPA snapshot or substitute OpenJDK 7
- `ruby2.0-dev`/`ruby2.0-tcltk` (`build-packages:157-158`) — check availability; `ruby1.8` itself is built
  from source under `ubuntu/ruby1.8-1.8.7.375` so that interpreter is covered regardless
- `linux-headers-3.13.0-24-generic` / `linux-source-3.13.0` point-release pinned in `builder.conf:18-29` —
  archive mirrors (even old-releases) often keep only the latest point release per series; you may need to
  relax `KVER*` to whatever trusty's final kernel point release actually is, rather than the exact
  `3.13.0-24` the 2016 build used
- `gcc-multilib`/`libc6-dev-amd64`/`lib64gcc1` (`build-packages:185-187`) are odd on a pure i386 build —
  verify they don't break `apt-get -f install`; likely vestigial from a shared amd64/i386 package list

---

## 2. Dead dependencies and workarounds

| Dependency | What it's for | Status | Workaround |
|---|---|---|---|
| `svn.linuxmce.org` (`builder.conf:75`) | **The actual LinuxMCE source.** `checkout-svn.sh:17` runs `svn co "$svn_url" $svn_branch_name` into `/var/lmce-build/svn`, and every downstream build script (`build-makerelease.sh`, `build-maindebs.sh`, `build-replacements.sh`, `import-databases.sh`, `create-repo.sh`) builds from that SVN checkout — **not** from the git clone of `Ubuntu_Helpers_NoHardcode` itself. This is the single biggest workaround needed. | Confirmed dead | Export the git tree at `ad6fca0e0c` into a plain directory under `/var/lmce-build/svn/trunk` (the layout `checkout-svn.sh` expects), skip `checkout-svn.sh` in `build.sh`, and point `svn_dir`/`svn_branch_name` at that export. Scripts also call `svn info ... | grep Revision` for version strings (see §3) — fake that output (e.g. a one-line shim script replacing `svn` on PATH that returns a fixed `Revision: a332f49a`-style string) since there's no live SVN to query. |
| `schema.linuxmce.org` (sqlCVS) | `import-databases.sh:66-71` does a **live `mysqldump`** of 6 build-schema databases (`main_sqlcvs_utf8`, `myth_sqlcvs`, `pluto_media`, `pluto_security`, `pluto_telecom`, `lmce_game`) that feed `pluto_main_build` (package/version metadata read by MakeRelease) and compile-time SQL/DCE code generation. This is a *schema source tree*, distinct from the owner's existing 10.04 production DB dump — the production dump cannot substitute for it directly. | Reachable but 403; treat as unusable | This is the highest-uncertainty item in the whole plan. Two paths: (a) ask on the LinuxMCE community/forum whether anyone has an sqlCVS dump or schema export from the 1404 era; (b) reconstruct a minimal sqlCVS schema by reverse-engineering from `pluto_main` table structures already present in the owner's 10.04 baseline dump (core: `/root/sysfixes-bak/baseline-1004-20261207/`; Drive: upgrade-1404/baseline-1004-20261207) plus whatever DCEGenerator expects — this is real engineering work, not a quick fix. Recommend trying (a) in parallel with starting everything else, and scoping a minimal reconstruction for just the packages needed for a first core+MD install (see §3) rather than all 160+571 entries. |
| `deb.linuxmce.org` | Install-time apt source for LinuxMCE packages, referenced in `install-all:231`, `install-common.sh:264`, `mce-install.sh:8` | Confirmed dead (stock nginx page, repo path 404) | This is actually the *easy* one: `create-repo.sh` already builds a local apt repo at `$local_mirror_dir` (`/var/www`, `builder.conf:46`) from the packages you build. Point those three call sites (or override via `builder.custom.conf`/your own `install-common.sh`) at your own local repo URL instead. |
| `rsync.linuxmce.org` / `download.linuxmce.org` | Skin/sample-media import | Confirmed dead, but moot — the only call sites in `import-external-files.sh:212-245` are already commented out in the source. No action needed. |
| `git.linuxmce.org` → `external/logitechmediaserver-deb` submodule | Squeezebox/Logitech Media Server plugin source | Confirmed dead | Drop the Logitech Media Server plugin from the first build (it's a convenience integration, not core functionality) or find a GitHub mirror of `logitechmediaserver-deb` / build `squeezelite`/`squeezeslave` (already vendored under `ubuntu/squeezelite-1.4`, `-1.8`, `squeezeslave-1.3-393`) without the server-side plugin. |
| `tschak.homelinux.com` (win32 binaries FTP) | Fallback source for Windows-side binaries | Unknown, but moot | `builder.conf:123` already sets `win32_create_fake="yes"`, so `import-win32bins.sh` takes the `fake_win32bins()` path and never touches this host. No action needed unless you specifically need real win32 binaries (unlikely for a core+MD build). |
| `www.avenard.org`, `debian.slimdevices.com` (extra apt repos) | Used only by `cd1-prepare.sh`/`finalizedvd.sh` | Moot | Both scripts are disabled in the active path (`cd1-prepare.sh`/`cd2-prepare.sh` are commented out in `prepare.sh`; DVD build is skipped via `do_not_build_sl_dvd`/`do_not_build_dl_dvd=yes`). No action needed for a first build. |
| `archive.ubuntu.com`/`security.ubuntu.com` | Standard Ubuntu mirrors, not LinuxMCE-specific | EOL for trusty | Use `old-releases.ubuntu.com` as noted in §1 — this is a generic Ubuntu EOL issue, not a LinuxMCE-specific dead dependency. |

---

## 3. Build order and effort, with a scoped-down first target

**Reconcile the "chicken and egg" MakeRelease step:** `build-makerelease.sh:61-67` compiles `pluto_main`,
`PlutoUtils`, `SerializeClass`, `DCE` (LibDCE), `WindowUtils`, `MakeRelease`, `MakeRelease_PrepFiles` from the
SVN(-replacement) checkout itself, then uses the resulting `MakeRelease` binary to package everything else
(`build-maindebs.sh:191`, `release-pkg.sh:88`). This has to succeed first, before anything else can be built —
it's effectively bootstrapping the packager from the same source tree it's about to package.

**Version strings will not match the recovered index exactly.** `version-helper.sh:9` generates
`VersionName="$Main_Version$(date -u +%y%m%d)$SVNrevision"` — a plain date+SVN-revision suffix. The
recovered index shows `2.0.0.47.201602141633+a332f49a` (date+*time*, plus a git-style `+<hash>`), which this
stock template doesn't produce. The 2016 build pipeline evidently ran a patched version of this script.
Don't chase byte-for-byte version matches — match on package *name* and the `2.0.0.47.` prefix, and verify
behavior instead (§4).

**Order:**
1. Bootstrap: export source, fake SVN info, stand up a minimal sqlCVS substitute scoped to just the
   databases/tables `pluto_main`, `PlutoUtils`, `SerializeClass`, `DCE`, `WindowUtils`, `MakeRelease`,
   `MakeRelease_PrepFiles` need to compile and run `import-databases.sh` without error
2. `build-makerelease.sh` — get `MakeRelease`/`MakeRelease_PrepFiles` compiled and copied to `$mkr_dir`.
   **This is the critical path and the highest-risk step**; if sqlCVS substitution is wrong, nothing past
   this point works.
3. `build-replacements.sh` — third-party packages, 34 top-level source trees under `ubuntu/`
   (`Coherence`, `asterisk`/`asterisk-11.7.0~dfsg`, `djmount`, `gsoap`, `libbluray`, `libcec-2.1.4`/`-3.0.1`,
   `libical`, `libsoxr`, `lirc-pluto`, `lmcevdr`, `lshwd`, `mbrola`, `motion`, `mplayer-svn26234`, `mtx`,
   `mythtv-0.27.5+fixes.20150921.fbd5ef3`, `ola`/`ola-0.9.7`, `pcsxr`, `platform`, `ruby1.8-1.8.7.375`,
   `sdlmame`, `shairport`, `spcp8x5`, `squeezelite-1.4`/`-1.8`, `squeezeslave`, `vdr-plugin-control`,
   `vdrnfofs`, `xine-lib-1.2.6`) plus `external/vdr/*`, `external/ola-0.9.0`, `external/hupnp/*`,
   `external/pthsem-2.0.8`, `external/bcusdk-0.0.5`, `external/openzwave-1.3.1224`, `external/qhttpserver`,
   and `external/logitechmediaserver-7.8.1` (drop its `-deb` submodule per §2). These are independent of
   each other and of step 4 — can build in parallel, and are lower-risk than step 2 since they're mostly
   upstream open-source projects with Debian packaging already vendored.
4. `import-databases.sh` for the remaining 5 sqlCVS databases, then `build-maindebs.sh` — the 160+233
   LinuxMCE-proper packages (`pluto-*`, `lmce-*`), using `MakeRelease` from step 2
5. `get-closed-source-debs.sh` — check what this actually needs; skip/stub if it's for packages you don't need
6. `create-repo.sh` — assembles everything into the local apt repo at `/var/www`

**Scope for "first core install" (core + one PXE media director, MythTV, Asterisk optional):**
You don't need all 571 index entries for a first trial. Core-essential LinuxMCE packages at minimum:
`pluto-dcerouter`, `pluto-dcecommon`, `pluto-dcegen`, `pluto-boot-scripts`, `pluto-database-settings`,
`pluto-createdevice`, `pluto-confirm-dependencies`, `pluto-app-server`, `lmce-core` plus whatever `lmce-md-meta`
equivalent exists at this revision for the MD. MythTV needs the matched `mythtv-0.27.5+fixes...` replacement
build plus `pluto-mythtv-plugin`/`pluto_myth`-family packages. Asterisk can be deferred (skip
`pluto-asterisk`/`lmce-asterisk`/`chan-sccp-b` for the first pass) per the owner's own note that it's optional.
Treat `cd1-packages`/`cd2-packages`/`cdK-packages` (91/754/925 entries) as **not relevant to this build path**
— they're only consumed by the disabled `cd1-prepare.sh`/`cd2-prepare.sh`/diskless-sync code, i.e. they matter
for building install media, not for building packages.

**Rough effort (for planning, not a commitment):**
- Bootstrap + sqlCVS substitute + MakeRelease working: the hard, uncertain part — could be anywhere from a
  few days (if a usable sqlCVS dump turns up from the community) to a couple of weeks (if it must be
  reconstructed from the production DB dump)
- Third-party replacements (`ubuntu/` + `external/`): mechanical once the build VM is set up correctly —
  mostly `dpkg-buildpackage` runs against vendored source, a few days total, parallelizable
- Core LinuxMCE packages via MakeRelease once step 2 works: relatively fast, hours to a day, since it's one
  tool iterating over package definitions
- Fixes F1–F23 re-verification against the rebuilt packages: ongoing, happens during the trial install, not
  a separate build-time cost

---

## 4. Checking the build against the recovered index

`lmce-1404-linuxmce-index.tsv` (571 rows: pool path, package, version, arch, size, SHA256, filename) is the
check target. Suggested verification, once `/var/www`'s local repo is populated:

1. **Name coverage**: diff the package names in the index against `dpkg-scanpackages`/`apt-cache` output
   from the local repo — every one of the 160 `2.0.0.47.201602141633+a332f49a`-tagged LinuxMCE packages and
   178 third-party replacement packages should have a same-named package in your build (version strings
   won't match exactly, per §3 — that's expected, not a failure)
2. **Dependency shape**: for the packages that do get built, compare `dpkg -I <built.deb>` dependency lines
   against what you'd expect from the index's package set (i.e. does your `pluto-mythtv-plugin` depend on
   a `mythtv` package version that's actually present in your build, the way the index's 178-entry
   third-party set was internally consistent)
3. **Size/SHA256 are not useful for verification** — they're specific to the exact 2016 build and will
   legitimately differ for a 2026 rebuild (different compiler, different toolchain point-releases).
   Don't treat a SHA mismatch as a problem; only a missing package name or a broken dependency chain is
   a real finding.
4. The real functional check is the trial install itself — install the rebuilt packages on a cloned VM,
   run the existing checker script against it (the one that gave "0 failures" on the 10.04 baseline), and
   work through fixes F1–F23 from the research notes as each surfaces or doesn't.

---

## Summary for the next decision

Every LinuxMCE-operated host is dead or useless (confirmed live today: `deb.linuxmce.org` and
`download.linuxmce.org` are bare nginx placeholders, `svn.linuxmce.org`/`rsync.linuxmce.org`/
`git.linuxmce.org` don't respond at all, `schema.linuxmce.org` is up but returns 403). The build toolkit
was designed to pull the real LinuxMCE source from SVN at build time, not to build from this git checkout
directly — so "build from GitHub" is a real reconstruction project, not a config tweak. The highest-risk,
highest-uncertainty piece is substituting for `schema.linuxmce.org` (sqlCVS); everything else has a
reasonably mechanical workaround. Recommend: stand up the VM per §1 now (that part is safe and useful
regardless), and in parallel spend a short, fixed amount of time asking the LinuxMCE community for an
sqlCVS dump or schema export before committing to reconstructing it from the production DB.
