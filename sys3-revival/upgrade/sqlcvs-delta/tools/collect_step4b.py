"""Inventory recoverable 2016 device-template evidence and missing lmce-* packages."""
import argparse
from collections import defaultdict
import csv
from pathlib import Path
import re
import subprocess


REVISION = "ad6fca0e0c"


def write_tsv(path, columns, rows):
    with path.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.writer(stream, dialect="excel-tab", lineterminator="\n")
        writer.writerow(columns)
        writer.writerows(rows)


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("repository", type=Path)
parser.add_argument("missing_ids", type=Path)
parser.add_argument("headers", type=Path)
parser.add_argument("release_index", type=Path)
parser.add_argument("seed_package_names", type=Path)
parser.add_argument("output_directory", type=Path)
args = parser.parse_args()
git = ["git", "-C", str(args.repository)]

templates = {}
for line in args.missing_ids.read_text(encoding="utf-8").splitlines():
    table, pk, symbol = line.split("\t")
    if table == "DeviceTemplate":
        templates[symbol] = int(pk)

headers = defaultdict(list)
for header in sorted(args.headers.glob("*Base.h")):
    source = header.read_text(encoding="latin-1")
    for symbol in re.findall(r"\bPK_DeviceTemplate_get_static\(\)\s*\{\s*return\s+(\w+)", source):
        if symbol not in templates:
            continue
        identifiers = [
            sorted(set(re.findall(pattern, source)))
            for pattern in (
                r"case (COMMAND_\w+_CONST):",
                r"\b(EVENT_\w+_CONST)\b\s*,",
                r"(DEVICEDATA_\w+_CONST)\b",
            )
        ]
        headers[symbol].append((header.name, *(",".join(names) for names in identifiers)))

package_files = defaultdict(list)
paths = subprocess.check_output([*git, "ls-tree", "-r", "--name-only", REVISION, "--", "src"],
                                encoding="utf-8").splitlines()
for path in paths:
    if path.endswith("/Package.Info"):
        result = subprocess.run([*git, "show", f"{REVISION}:{path}"], capture_output=True, check=True)
        source = result.stdout.decode("latin-1")
        match = re.search(r"^desc\s*=.*?#(\d+)\b", source, re.MULTILINE)
        if match and int(match[1]) in templates.values():
            package_files[int(match[1])].append(path)

write_tsv(
    args.output_directory / "04b-template-evidence.tsv",
    ("template_id", "constant", "package_info_paths", "generated_header", "handled_command_constants",
     "event_constants_referenced", "device_data_constants_referenced"),
    ((pk, symbol, ",".join(package_files[pk]), *evidence)
     for symbol, pk in sorted(templates.items(), key=lambda item: item[1])
     for evidence in headers[symbol] or [("", "", "", "")]),
)
seed_names = set(args.seed_package_names.read_text(encoding="utf-8").splitlines())
with args.release_index.open(encoding="utf-8", newline="") as stream:
    index = csv.DictReader(stream, dialect="excel-tab")
    missing_packages = sorted({
        (row["package"], row["version"], row["arch"], row["sha256"], row["filename"])
        for row in index if row["package"].startswith("lmce-") and row["package"] not in seed_names
    })
write_tsv(
    args.output_directory / "04b-package-evidence.tsv",
    ("package", "version", "architecture", "sha256", "recovered_index_path"),
    missing_packages,
)
print(f"{len(templates)} missing template IDs, {sum(bool(x) for x in headers.values())} "
      f"with a generated header, {sum(bool(x) for x in package_files.values())} with Package.Info; "
      f"{len({row[0] for row in missing_packages})} distinct lmce-* package names lack a seed source name")
