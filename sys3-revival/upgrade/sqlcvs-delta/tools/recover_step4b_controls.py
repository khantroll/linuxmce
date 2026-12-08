"""Recover checked APT package metadata from the DVD's decompressed SquashFS blocks."""
import argparse
import csv
import mmap
from pathlib import Path
import re


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("blocks", type=Path)
parser.add_argument("inventory", type=Path)
parser.add_argument("output", type=Path)
args = parser.parse_args()
fields = ("Package", "Version", "Architecture", "SHA256", "Filename")
metadata = ("Source", "Pre-Depends", "Depends", "Recommends", "Provides", "Conflicts", "Replaces")
with args.inventory.open(encoding="utf-8", newline="") as stream:
    inventory = {
        tuple(row[name] for name in ("package", "version", "architecture", "sha256", "recovered_index_path"))
        for row in csv.DictReader(stream, dialect="excel-tab")
    }

# Package identity includes the hash and filename from the recovered index.
# Reject stray stanzas and other versions discovered elsewhere in the image.
stanza = re.compile(rb"Package: [a-z0-9.+-]+\n(?:[A-Z][A-Za-z0-9-]*: [^\n]*\n(?: [^\n]*\n)*)+")
found = {}
with args.blocks.open("rb") as stream, mmap.mmap(stream.fileno(), 0, access=mmap.ACCESS_READ) as image:
    for match in stanza.finditer(image):
        record = dict(re.findall(r"^([A-Za-z0-9-]+): (.*)$", match[0].decode("utf-8", "replace"), re.M))
        key = tuple(record.get(field, "") for field in fields)
        if key in inventory:
            values = tuple(record.get(field, "") for field in metadata)
            if key in found and found[key] != values:
                raise SystemExit(f"Conflicting APT stanzas for {key[0]} {key[1]}")
            found[key] = values

with args.output.open("w", encoding="utf-8", newline="") as stream:
    writer = csv.writer(stream, dialect="excel-tab", lineterminator="\n")
    writer.writerow((*fields, *metadata))
    writer.writerows((*key, *values) for key, values in sorted(found.items()))
print(f"{len(found)}/{len(inventory)} indexed package revisions matched full stanzas; "
      f"{len({key[0] for key in found})} distinct names")
