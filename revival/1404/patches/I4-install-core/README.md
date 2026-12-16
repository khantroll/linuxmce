# I4 (I4a-I4c): install-helpers/install-core.sh: reuse the existing Core and MD

**Files:** src/install-helpers/install-core.sh

**Diff:** `install-core.sh.diff` (unified diff against the file at ad6fca0e0c). Apply from the top of the tree with `patch -p1 < install-core.sh.diff`. On the `revival-1404` branch it is already applied in the source tree.

## What

- I4a: `Create_And_Config_Core` reuses an existing Core and sets `PK_Device` to it (upstream comment: `TODO: FIXME: Check and do only if not done!`).
- I4b: `Create_And_Config_Hybrid_MD` selects the MD controlled by this Core, newest first, instead of the first MD in the table.
- I4c: `Create_And_Config_Hybrid_MD` creates an MD only if this Core has none; otherwise it logs "Media Director N already exists, not creating another".

## Why

The installer and first boot each created a Core (and an MD), so two Core trees resulted.

## Log

Items 90, 92 and 94-97.

## Tested

Full runs 3 and 4 (I4c result correct; its log message is not captured in `firstboot.log`).

## In the built 14.04 artifacts?

Yes: `lmce-install-scripts ... +fix1404r4`.
