# LinuxMCE 14.04 (trusty i386) revival build

This folder records how LinuxMCE was rebuilt from source for Ubuntu 14.04 i386 in December 2026, on top of upstream commit `ad6fca0e0c` (the 2016 tree used for the original 14.04 DVD). The source changes themselves are committed in the tree on this branch; this folder holds the build notes, the scripts that were run, the patch set as separate unified diffs, and the list of what was left out.

The day-by-day history (times, snapshots, evidence, rollback) is in the Revival Log, a private Google Doc. Item numbers below refer to it.

## Contents

| Path | What |
|---|---|
| `BUILD.md` | How to reproduce the 14.04 packages, repository and ISOs from a clean checkout, plus the artifact checksums |
| `patches/I1-...` to `patches/I9-...` | Installer and first-boot fixes, one folder per fix: diff against the original file and a README (what, why, log item, test status, whether it is in the built artifacts) |
| `build-patches/` | Build-system changes (ONVIF regeneration off, Android exclusion on i386, replacement build order, softhddevice rules, pluto_myth schema), as diffs against ad6fca0e0c |
| `package-exclusions.md` | Packages and files that are excluded, stubbed or placeholders in this build |
| `build-db-changes.md` | Changes made in the build databases (sqlCVS), which are not files in git |
| `build-env/` | `builder.custom.conf`, the `svn` shim, the build host's package list, the Android placeholder control file, the repository's public signing key |
| `scripts/` | `build-repo-1404.sh` (signed apt repo), `test-repo-1404.sh`, `build-install-iso-1404.sh` (all-in-one install ISO) |
| `snd-intel8x0-fix/` | Intel AC'97 sound driver with a kernel panic fixed: patch, source and package script |
| `post-iso/` | Fixes made after the ISO was built (Num Lock, keyboard captions, city auto-select). Not applied in this branch's tree |

## Status (2026-12-20)

- Build from source: complete. 163 MakeRelease packages plus replacements and the sound driver give 298 packages.
- Signed repository: hosted at `https://repo.nedragaardkeep.quest/site/1404/`.
- Install ISO: installs the core without internet, MythTV included. Tested on clean VMs.
- AV wizard: falls back to a smaller mode when the screen cannot really show 720p, so it is no longer clipped (item 157).
- KDE desktop button: works on the core; the minimal KDE desktop is installed from the ISO (item 157). The media director image change is built but not yet tested.
- Core plus diskless media director reach the Orbiter main menu. Building the media director image still needs internet once.

Related branch: `sys3-revival-1004` (based on upstream master) holds the earlier notes, the sqlCVS reconstruction scripts and the same installer diffs under `sys3-revival/upgrade/`.
