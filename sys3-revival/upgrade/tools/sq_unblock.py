# Walk the data area of a (truncated) gzip squashfs and write every block decompressed, in order.
import sys, mmap, zlib
src, dst, start, bs = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
f=open(src,'rb'); m=mmap.mmap(f.fileno(),0,access=mmap.ACCESS_READ); n=len(m)
o=open(dst,'wb'); p=start+96; z=r=0
while p < n:
    if m[p] == 0x78:
        d=zlib.decompressobj()
        try:
            out=d.decompress(m[p:p+bs+4096], bs)
            if d.eof:
                used=len(m[p:p+bs+4096])-len(d.unused_data)
                o.write(out); p+=used; z+=1; continue
        except zlib.error: pass
    o.write(m[p:p+bs]); p+=bs; r+=1
print('zlib blocks', z, 'raw blocks', r)
