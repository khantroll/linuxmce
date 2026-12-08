# Pull apt Packages stanzas for LinuxMCE packages out of a decompressed image dump.
import sys, mmap, re, collections
fh=open(sys.argv[1],'rb'); m=mmap.mmap(fh.fileno(),0,access=mmap.ACCESS_READ)
pat=re.compile(rb'Package: [a-z0-9.+-]+\n(?:[A-Z][A-Za-z0-9-]*: [^\n]*\n(?: [^\n]*\n)*)+')
copies=collections.defaultdict(dict)
for mo in pat.finditer(m):
    st=mo.group(0).decode('utf8','replace')
    fl=dict(re.findall(r'^([A-Za-z0-9-]+): (.*)$', st, re.M))
    fn=fl.get('Filename','')
    if not fn or 'Version' not in fl: continue
    key=fn.split('/')[0:3]
    copies['/'.join(key)][(fl['Package'],fl['Version'],fl.get('Architecture'))]=fl
for k,v in sorted(copies.items(), key=lambda x:-len(x[1]))[:15]:
    print(len(v), k)
best=[k for k,v in copies.items() if any(p.startswith(('pluto','lmce')) for p,_,_ in v)]
with open(sys.argv[2],'w') as o:
    o.write('pool\tpackage\tversion\tarch\tsize\tsha256\tfilename\n')
    seen=set()
    for k in best:
        for (p,ver,a),fl in sorted(copies[k].items()):
            if (p,ver,a) in seen: continue
            seen.add((p,ver,a))
            o.write('\t'.join([k,p,ver,a or '',fl.get('Size',''),fl.get('SHA256',''),fl.get('Filename','')])+'\n')
print('lmce pools', best, 'rows', len(seen))
