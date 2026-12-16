# I8b: Text_To_Speech/mkr_postinst.sh: festvox voice no longer downloaded from the dead host

**Files:** src/Text_To_Speech/mkr_postinst.sh

**Diff:** `i8b-festvox.diff` (unified diff against the file at ad6fca0e0c). Apply from the top of the tree with `patch -p1 < i8b-festvox.diff`. On the `revival-1404` branch it is already applied in the source tree.

## What

Uses `festvox_cmu_us_slt_arctic_hts.tar.gz` from the install media (`lmce-repo/extras/`) or `LMCE_FESTVOX_URL` if present; otherwise installs Ubuntu's `festvox-kallpc16k` and exits cleanly.

## Why

The postinst fetched the voice from www.linuxmce.org. The project is gone and the domain may now belong to someone else, and a failed download left the TTS package half configured.

## Log

Item 104.

## Tested

Shell syntax check only. The original CMU tarball has not been recovered, and the default-voice DB row still names voice_cmu_us_slt_arctic_hts, so the voice name needs checking at the next test install.

## In the built 14.04 artifacts?

No. Source only.
