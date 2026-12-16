#!/bin/bash
# sys3-1404 I8: deb.linuxmce.org is gone. Publishing now means rebuilding the signed local repo
# (see sys3-revival/upgrade/installer-1404/build-repo-1404.sh) and copying it to the install media / hosted mirror.
echo "update-repo.sh: the old deb.linuxmce.org upload is retired; run build-repo-1404.sh instead." >&2
exit 1
