# I6: ConfirmDependencies_Debian.sh: skip dead repository hosts

**Files:** src/ConfirmDependencies_Script_Offline/ConfirmDependencies_Debian.sh

**Diff:** `ConfirmDependencies_Debian.sh.diff` (unified diff against the file at ad6fca0e0c). Apply from the top of the tree with `patch -p1 < ConfirmDependencies_Debian.sh.diff`. On the `revival-1404` branch it is already applied in the source tree.

## What

Before adding a package's repository from `pluto_main.RepositorySource_URL`, skip it if its host is on a dead-host list (default `deb.linuxmce.org deb.plutohome.com`; override with `DeadRepoHosts="..."` in `/etc/pluto.conf`) and log "Skipping dead repository". Interim; the database rows stay.

## Why

After install, every device change (for example the AV Wizard adding the Orbiter) put `deb.linuxmce.org` back into `sources.list`, so the next `apt-get update` failed.

## Log

Item 99.

## Tested

On the run 3 core with devices set to reconfigure: `Config_Device_Changes.sh` exited 0 and skipped the dead source. Included in full run 4 and the ISO install.

## In the built 14.04 artifacts?

Yes: `lmce-install-scripts ... +fix1404r4`.
