# I3: BootScripts/Network_Parameters.sh: read settings from the Core only

**Files:** src/BootScripts/Network_Parameters.sh

**Diff:** `Network_Parameters.sh.diff` (unified diff against the file at ad6fca0e0c). Apply from the top of the tree with `patch -p1 < Network_Parameters.sh.diff`. On the `revival-1404` branch it is already applied in the source tree.

## What

Each read (hostname, domain, PPPoE, IPv4/IPv6 interfaces, IPv6 tunnel, VPN) is limited to the Core device (DeviceTemplate 7), first Core only. Same result on a correct install.

## Why

The reads had no device filter. With a stray row both values came back joined by a space (`netmask 255.255.255.0 eth0`), giving a duplicate `eth0:1` stanza and an internal interface that never came up.

## Log

Items 90 and 92.

## Tested

Full runs 3 and 4.

## In the built 14.04 artifacts?

Yes: `pluto-boot-scripts_2.0.0.47.26121030000+fix1404_i386.deb`.
