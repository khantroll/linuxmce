# lmce-snd-intel8x0-fix

Ubuntu 14.04's `snd-intel8x0` driver (Intel AC'97 sound, also what VirtualBox emulates) can panic the whole machine on a multi-processor system. Closing a sound stream on one CPU frees `substream->runtime` while the interrupt handler on another CPU is still inside `snd_pcm_period_elapsed()`:

    BUG: unable to handle kernel NULL pointer dereference at 000000a8

LinuxMCE opens and closes sound streams at every start-up, which is when it was seen.

`intel8x0-close-race.patch` makes each `.close` wait for a running interrupt handler (`synchronize_irq`). Later kernels solve it the same way in the PCM core (`card->sync_irq`, v5.6).

- `intel8x0-4.4.0-148-generic.c`: patched file from linux-lts-xenial 4.4.0-148.174~14.04.1 (core)
- `intel8x0-3.16.0-77-generic.c`: patched file from linux-lts-utopic 3.16.0-77.99~14.04.1 (media directors)
- `build-deb.sh`: builds the package. It puts the driver in `/lib/modules/<version>/updates`, so Ubuntu's file stays in place and removing the package brings it back. Other kernel versions are left alone. At installation it also replaces the running driver when sound is not in use, because the first shutdown after a fresh install hit the crash with the old driver still loaded.

The driver is GPL-2+.

Test (item 156): with the race window held open by a delay, Ubuntu's driver panicked within a minute, twice; the patched one ran without a hit. The packaged 4.4 driver then ran about 140,000 open/start/close cycles in 15 minutes without a fault.
