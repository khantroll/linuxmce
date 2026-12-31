#!/usr/bin/env python3
# revival/2404: normalize the Depends field of a generated debian/control.
# dh-make 2.202304 (Ubuntu 24.04) writes the Depends template on several lines:
#   Depends:
#    ${shlibs:Depends},
#    ${misc:Depends},
# MakeRelease's sed only rewrites the "Depends:" line, so the template's
# continuation lines stay behind and dpkg >= 1.22 rejects the resulting empty
# dependency entries. Older dh-make wrote everything on one line.
# This folds continuation lines into the Depends field, drops empty entries,
# and drops ${misc:Depends} (empty for every MakeRelease package on 22.04).
import sys
p = sys.argv[1]
lines = open(p).read().split("\n")
out = []
i = 0
while i < len(lines):
    l = lines[i]
    if l.startswith("Depends:"):
        parts = [l[len("Depends:"):]]
        j = i + 1
        while j < len(lines) and lines[j].startswith(" "):
            parts.append(lines[j])
            j += 1
        items = [x.strip() for x in ",".join(parts).split(",")]
        items = [x for x in items if x and x != "${misc:Depends}"]
        # Ubuntu 24.04 renamed or removed these packages. Apply this here as well
        # as in the build database because some old defaults have no distro filter.
        renamed = {
            "libcec4": "libcec6",
            "libconfuse0": "libconfuse2",
            "liblinphone5": "liblinphone11t64",
            "qtdeclarative5-qtquick2-plugin": "qml-module-qtquick2",
            "qtdeclarative5-qtmultimedia-plugin": "qml-module-qtmultimedia",
            "libqt5qml-graphicaleffects": "qml-module-qtgraphicaleffects",
        }
        normalized = []
        existing = {x.split()[0] for x in items if x.split()[0] not in renamed}
        for x in items:
            if x in renamed:
                replacement = renamed[x]
                if replacement in existing:
                    continue
                x = replacement
                existing.add(replacement)
            if x not in normalized:
                normalized.append(x)
        items = normalized
        out.append("Depends: " + ", ".join(items))
        i = j
        continue
    out.append(l)
    i += 1
open(p, "w").write("\n".join(out))
