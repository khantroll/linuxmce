#!/usr/bin/env python3
# Build lmce-avwizard-skin-basic from the AV Wizard graphics in this source tree.
# Usage: build-avwizard-skin.py OUTPUT_DIR
import os, sys, shutil, tempfile, subprocess
from pathlib import Path

root = Path(__file__).resolve().parents[2]
src = root / "src/AVWizard/WizardGUI/StartUpWizard/wiz_pixmaps"
if len(sys.argv) != 2:
    raise SystemExit("usage: build-avwizard-skin.py OUTPUT_DIR")
out = Path(sys.argv[1]).resolve()
out.mkdir(parents=True, exist_ok=True)
deb = out / "lmce-avwizard-skin-basic_2.0.0.52~noble1_all.deb"
with tempfile.TemporaryDirectory() as tmp:
    pkg = Path(tmp) / "pkg"
    dest = pkg / "usr/pluto/wiz_pixmaps"
    dest.mkdir(parents=True)
    (pkg / "DEBIAN").mkdir()
    files = sorted(src.iterdir())
    if not files:
        raise SystemExit("no AV Wizard graphics found")
    for f in files:
        if f.is_file():
            shutil.copyfile(f, dest / f.name)
            os.chmod(dest / f.name, 0o644)
    # AV Wizard supplies default values for every setting not overridden here.
    (dest / "skin.xml").write_text('<?xml version="1.0"?>\n<Object>\n</Object>\n')
    size = sum(f.stat().st_size for f in dest.iterdir())
    (pkg / "DEBIAN/control").write_text(
        "Package: lmce-avwizard-skin-basic\n"
        "Version: 2.0.0.52~noble1\n"
        "Architecture: all\n"
        "Maintainer: LinuxMCE Developers <developers@linuxmce.org>\n"
        "Section: misc\n"
        "Priority: optional\n"
        "Installed-Size: %d\n" % ((size + 1023) // 1024) +
        "Provides: pluto-avwizard-skin-basic\n"
        "Description: Basic LinuxMCE AV Wizard skin\n"
    )
    (pkg / "DEBIAN/conffiles").write_text("/usr/pluto/wiz_pixmaps/skin.xml\n")
    for d in [pkg] + [p for p in pkg.rglob("*") if p.is_dir()]:
        os.chmod(d, 0o755)
    subprocess.check_call(["dpkg-deb", "--root-owner-group", "-Zxz", "-b", str(pkg), str(deb)])
print(deb)
