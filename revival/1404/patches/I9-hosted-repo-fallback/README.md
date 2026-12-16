# I9: mce-install.sh: signed hosted-repo fallback

**Files:** src/new-installer/mce-install.sh

**Diff:** `i9-hosted-repo-fallback.diff` (unified diff against the file at ad6fca0e0c; Applies on top of I1 and I7.). Apply from the top of the tree with `patch -p1 < i9-hosted-repo-fallback.diff`. On the `revival-1404` branch it is already applied in the source tree.

## What

New `FetchHostedRepo`: when no media repo is found, downloads `https://repo.nedragaardkeep.quest/site/1404` (override `LMCE_REPO_URL`) into the local deb-cache, only after `gpgv` verifies `Release.gpg` against the Revival key. `RepositorySource_URL` rows are left alone.

## Why

Second half of Jeffrey's "both" decision (item 100): a hosted repo for installs without the media.

## Log

Items 105-106.

## Tested

Syntax check; the fetch and verify steps were run by hand against the live host (297 packages, good signature). Not yet exercised in a full install.

## In the built 14.04 artifacts?

No. The ISO carries the I7 version of `mce-install.sh`.
