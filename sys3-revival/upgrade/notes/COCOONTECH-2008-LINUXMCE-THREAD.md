# Notes: CocoonTech thread "Linux MCE" (2008)

Source: https://cocoontech.com/threads/linux-mce.11264/ (read 2026-12-08; one page, 11 posts,
Oct 5-11, 2008). Saved for later consideration when planning upgrades. Everything here describes
LinuxMCE in 2008 (Kubuntu 7.10 era), not 10.04 or later.

## What the thread says

- **Origins / database.** LinuxMCE grew out of Plutohome, announced about 2006. Plutohome's sqlCVS
  let users upload enhancements to a central server (with approval) so others could reuse them. A
  poster called LinuxMCE's approach a "traditional CVS database" by comparison. (In practice,
  LinuxMCE kept sqlCVS; see SQLCVS-SUBSTITUTE.md.)
- **Serial drivers.** Plutohome had a generic serial device driver utility intended to make new
  drivers (for example UPB) easy. A poster complained that development had focused only on Z-Wave.
- **Z-Wave.** The Z-Wave driver was ported from other home automation software, then redesigned
  by "hari" for reliability.
- **HAI / Elk.** Asked about; no answer in the thread.
- **Install coupling.** The DVD installed the whole Kubuntu OS. The CD installer for an existing
  system needed the exact expected Kubuntu release (one user had to go from "Kubuntu 8.0" back to 7.10).
- **Network topology.** LinuxMCE expected two NICs and to be the home router/DHCP server, or else
  created a virtual subnet on one NIC. The stated reason was plug-and-play: automatic discovery and
  setup of devices, including Cisco phone firmware flashing and IP camera configuration. One user
  ran a single NIC behind an external firewall with the router's DHCP off, with no throughput
  problem (~20 Mbps cable), and found VoIP port setup "tricky".
- **Security concerns.** Several posters objected to the HA/security system also being the
  internet gateway (exposure to scans, DDoS, odd traffic affecting the whole house).
- **Reputation.** "Works very well" if set up as designed; fighting the design is "a prescription
  for frustration". Called "the Frankenstein of Home Automation" needing dedicated, compatible
  hardware. Compared favourably with Crestron/AMX ("glorified remote controls"); Mi Casa Verde
  (Vera) and Popcorn Hour suggested as simpler alternatives.

## Points to consider for the upgrades

1. **Release coupling.** LinuxMCE has always been tied to one exact Ubuntu release. Expect each
   step (14.04, 16.04, 18.04, 24.04) to need its own package set and install path, not a simple
   dist-upgrade.
2. **Router role.** Decide, before 24.04 feature work, whether the core must stay the router/DHCP
   server or can run behind an existing router while keeping device auto-discovery (DHCP/PXE for
   media directors, phone and camera provisioning). Our test lab already uses an internal
   network for the MD.
3. **Gateway security.** If the core stays the gateway, its firewall and exposed services need a
   review at each upgrade step; consider separating the gateway role from the home-automation and
   security role.
4. **Z-Wave.** The 2008 driver lineage is long replaced (the repo has openzwave 1.3.1224). Modern
   Z-Wave stacks and USB sticks will need checking at the 18.04 and 24.04 steps.
5. **Serial / generic device framework.** The unfinished generic serial driver idea is a
   candidate for later feature work (UPB, other serial gear).
6. **HAI / Elk.** Unanswered in 2008; check the repo for Omni/Elk device templates before
   promising either.
7. **Documentation.** 2008 users found docs and support immature; keep this project's notes
   current as each step lands.

Not covered by the thread: MythTV, media directors, orbiters, Insteon, X10, HVAC.
