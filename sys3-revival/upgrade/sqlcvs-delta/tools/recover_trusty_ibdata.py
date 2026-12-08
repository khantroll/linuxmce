"""Reconstruct the InnoDB system tablespace of the February 2016 DVD.

Input is the block stream emitted by sq_unblock.py from the recovered image.
Confirm the output hash and run MySQL 5.5 innochecksum before opening a copy.
"""
import argparse
from collections import Counter
import hashlib
import mmap
from pathlib import Path
import struct


START = 936966766
PAGE_SIZE = 16384
EXPECTED_PAGES = 4736
EXPECTED_FREE_LIMIT = 3904
EXPECTED_SHA256 = "26c2470f8274220607aea423cac3c5a97d2ae2ee4f366d6464d6994931996fcf"
EXPECTED_REDO_SHA256 = (
    "602643cbebacfd68910eb5d2221f123e727c1dfac4d3b16ab1a8c7cea2d957aa",
    "4fe4154ef5cb347053d584896ebf4a0f76136e3842a30aeef0a14185a75b6ef6",
)


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("blocks", type=Path)
parser.add_argument("output", type=Path)
parser.add_argument("--redo-dir", type=Path, help="Also recover the two original redo logs")
args = parser.parse_args()
with args.blocks.open("rb") as source, mmap.mmap(source.fileno(), 0, access=mmap.ACCESS_READ) as image:
    pages, free_limit = struct.unpack_from(">II", image, START + 46)
    if (pages, free_limit) != (EXPECTED_PAGES, EXPECTED_FREE_LIMIT):
        raise SystemExit("Unexpected InnoDB space header")
    end = START + PAGE_SIZE * free_limit
    if end > len(image):
        raise SystemExit("The input ends inside the allocated portion of the tablespace")
    counts = Counter()
    highest_lsn = 0
    empty_page = bytes(PAGE_SIZE)
    for number in range(free_limit):
        offset = START + PAGE_SIZE * number
        page = image[offset:offset + PAGE_SIZE]
        if page == empty_page:
            counts["zero"] += 1
            continue
        if 64 <= number < 192:
            # The doublewrite slots intentionally contain copies of other pages.
            counts["doublewrite"] += 1
            continue
        page_number = struct.unpack_from(">I", page, 4)[0]
        space_id = struct.unpack_from(">I", page, 34)[0]
        if page_number != number or space_id != 0 or page[20:24] != page[-4:]:
            raise SystemExit(f"Invalid page placement or LSN trailer at page {number}")
        highest_lsn = max(highest_lsn, struct.unpack_from(">Q", page, 16)[0])
        counts["placed"] += 1
    flushed_lsn = struct.unpack_from(">Q", image, START + 26)[0]
    if highest_lsn != flushed_lsn:
        raise SystemExit("Unexpected flushed LSN")

    payload = image[START:end]
    digest = hashlib.sha256(payload)
    for _ in range(pages - free_limit):
        digest.update(empty_page)
    if digest.hexdigest() != EXPECTED_SHA256:
        raise SystemExit("Reconstructed tablespace SHA-256 differs from the inspected input")
    with args.output.open("xb") as target:
        target.write(payload)
        target.truncate(PAGE_SIZE * pages)
    if args.redo_dir:
        log_size = 5 * 1024 * 1024
        log_start = START - 2 * log_size
        for offset in (512, 1536):
            position = log_start + offset
            number, checkpoint_lsn, checkpoint_offset, buffer_size = struct.unpack_from(
                ">QQII", image, position
            )
            free_limit_magic = struct.unpack_from(">I", image, position + 300)[0]
            if (number not in (128, 129) or checkpoint_lsn != flushed_lsn
                    or not 0 < checkpoint_offset < 2 * log_size
                    or buffer_size != 8 * 1024 * 1024 or free_limit_magic != 1441231243):
                raise SystemExit("Unexpected redo log checkpoint")
        for number in range(2):
            position = log_start + log_size * number
            chunk = image[position:position + log_size]
            chunk_hash = hashlib.sha256(chunk).hexdigest()
            if chunk_hash != EXPECTED_REDO_SHA256[number]:
                raise SystemExit(f"Unexpected SHA-256 for redo log {number}")
            with (args.redo_dir / f"ib_logfile{number}").open("xb") as target:
                target.write(chunk)
            print(f"ib_logfile{number} SHA-256 {chunk_hash}")

print(f"{dict(counts)}; {pages - free_limit} zero-filled pages above the free limit")
print(f"SHA-256 {digest.hexdigest()}")
