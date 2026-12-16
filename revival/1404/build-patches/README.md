# Build-system patches (all applied in this branch's tree)

| Diff | Change | Log |
|---|---|---|
| `Advanced_IP_Camera-Makefile-no-onvif-regen.diff` | `bin: onvif` -> `bin: #onvif`: use the checked-in ONVIF/gSOAP sources instead of regenerating them with wsdl2h from oasis-open.org (which failed: missing tool, then TLS). Same as upstream master 557ccbc557. Needs gsoap/libgsoap-dev installed. | 72 |
| `build-maindebs-exclude-android-i386.diff` | The trusty case excluded Android qOrbiter packages 879,881 only for amd64/armhf; builder.conf uses i386, so they were built and failed (no SDK/NDK). | 74 |
| `build-replacements-trusty-order-and-chan-sccp-b.diff` | Builds xine-lib, platform and libcec before vdr-xineliboutput and dpkg -i's their debs (removing libxine-dev first); dpkg -i libhupnp-core before hupnp_av; restores chan-sccp-b (I5). | 64-65, 86, 92 |
| `softhddevice-debian-rules.diff` | vdr-plugin-softhddevice: `dh --with vdrplugin` instead of the missing `/usr/share/vdr-dev/dependencies.sh`. | 65 |
| `pluto_myth-reconstructed-schema.diff` | MythTV plugin postinst creates the reconstructed pluto_myth.Picture table when myth.sqlcvs is absent; adds `src/database/pluto_myth-Picture.sql`. Needs the DB change in `../build-db-changes.md`. | 20, 78 |
