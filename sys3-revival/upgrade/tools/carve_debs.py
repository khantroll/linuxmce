# Carve .deb (ar) archives from a truncated ISO/squashfs image and verify each member.
import sys, mmap, os, io, tarfile, gzip, lzma, bz2, hashlib
src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
MAGIC = b"!<arch>\ndebian-binary   "
f = open(src, 'rb'); m = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ); n = len(m)
def members(pos):
    p = pos + 8; res = []
    while p + 60 <= n:
        h = m[p:p+60]
        if h[58:60] != b"`\n": break
        name = h[0:16].decode('latin1').strip().rstrip('/')
        size = int(h[48:58].decode('latin1').strip())
        res.append((name, p+60, size)); p += 60 + size + (size & 1)
        if name.startswith('data.tar'): break
    return res, p
def opentar(name, blob):
    if name.endswith('.gz'): blob = gzip.decompress(blob)
    elif name.endswith('.xz') or name.endswith('.lzma'): blob = lzma.decompress(blob)
    elif name.endswith('.bz2'): blob = bz2.decompress(blob)
    return tarfile.open(fileobj=io.BytesIO(blob))
ok = bad = cut = 0; pos = 0; rows = []
while True:
    pos = m.find(MAGIC, pos)
    if pos < 0: break
    mem, end = members(pos)
    if not mem or not mem[-1][0].startswith('data.tar') or end > n:
        cut += 1; pos += 8; continue
    pkg = ver = arch = '?'; status = 'ok'
    try:
        for name, off, size in mem:
            if name.startswith('control.tar'):
                t = opentar(name, m[off:off+size])
                for ti in t.getmembers():
                    if ti.name.lstrip('./') == 'control':
                        for line in t.extractfile(ti).read().decode('utf8','replace').splitlines():
                            k, _, v = line.partition(': ')
                            if k == 'Package': pkg = v
                            elif k == 'Version': ver = v
                            elif k == 'Architecture': arch = v
            elif name.startswith('data.tar'):
                t = opentar(name, m[off:off+size]); t.getmembers()
    except Exception as e:
        status = 'bad:' + type(e).__name__
    blob = m[pos:end]
    if status == 'ok':
        fn = f"{pkg}_{ver.replace(':','%3a')}_{arch}.deb"
        open(os.path.join(out, fn), 'wb').write(blob); ok += 1
    else: bad += 1
    rows.append(f"{status}\t{pkg}\t{ver}\t{arch}\t{len(blob)}\t{pos}\t{hashlib.sha256(blob).hexdigest()}")
    pos = end
open(os.path.join(out, '..', 'carve-report.tsv'), 'w').write("status\tpackage\tversion\tarch\tbytes\toffset\tsha256\n" + "\n".join(rows) + "\n")
print(f"verified {ok}, failed {bad}, truncated/unparsable {cut}")
