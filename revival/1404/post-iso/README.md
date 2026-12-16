# Fixes made after the 14.04 ISO was built (not applied in this branch's tree)

These were developed and tested by hand on the test VMs after `lmce-install-1404.iso` was built. They are kept here as patches so the tree on this branch matches what the shipped packages and ISO were built from. Fold them into the tree for the next build.

| File | Change | Log | Status |
|---|---|---|---|
| `xwm-numlock.diff` | `src/BootScripts/XWM_Wrapper.sh`: run `numlockx on` at X start if installed. | 112 | Tested on LMCE-test-1404c. Still open: add numlockx as a package dependency. |
| `05-keyboard-captions.sql` | Data change for the build's main sqlCVS DB: put the digit on the first line of the on-screen keyboard captions so digits show in the setup wizard. Orbiter must be regenerated afterwards. | 112 | Confirmed by Jeffrey on LMCE-test-1404c (item 113 update). Needs folding into the sqlCVS seed. |
| `osd-city-autoselect.diff` | `src/Orbiter/Linux/OSDScreenHandler.cpp`: if no row is selected and the city list has exactly one row, use it. Fixes "Error retrieving longitude, latitude and time zone". Identical to the change in the build VM's tree. | 113 | Confirmed by Jeffrey ("It works"). |

Also open from items 114-115 (no diffs yet): `Diskless_CreateTBZ.sh` installs `id-my-disc`, which no longer exists in trusty (use `lmce-media-identifier`); the generated `/tftpboot` files get mode 640/750 from the installer's umask 027, so atftpd cannot read them; and the installer did not run CreateDisklessImage.
