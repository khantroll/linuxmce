# Compare 2016 sql2cpp layout (layout-2016.tsv) with the seed's information_schema (layout-seed.tsv)
import sys, collections
new = collections.defaultdict(list); old = collections.defaultdict(list)
for l in open(sys.argv[1]):
    t,i,c,ty,ml,d,n = l.rstrip('\n').split('\t'); new[t].append((c,ty,ml,d,n))
for l in open(sys.argv[2]):
    t,i,c,ty,ml,d,n = l.rstrip('\n').split('\t'); old[t].append((c,ty,ml,d,n))
STR = {'varchar','char','text','mediumtext','longtext','tinytext','timestamp','datetime','date','time','blob','mediumblob','longblob','tinyblob','enum','set'}
NUM = {'int','tinyint','smallint','mediumint','bigint','float','double','decimal'}
for t in sorted(new):
    if t not in old: print(f"{t}\tTABLE_MISSING"); continue
    nc = [x[0] for x in new[t]]; oc = [x[0] for x in old[t]]
    if [c for c in nc if c in oc] != [c for c in oc if c in nc]:
        print(f"{t}\tORDER\tseed={','.join(oc)}\t2016={','.join(nc)}")
    od = {x[0]: x for x in old[t]}
    for c,ty,ml,d,n in new[t]:
        if c not in od: print(f"{t}\tCOL_MISSING\t{c}\t{ty}\t{ml}\t{d}"); continue
        _,oty,oml,odf,on = od[c]
        if ty=='string' and oty in NUM: print(f"{t}\tTYPE\t{c}\tseed={oty}\t2016=string({ml})")
        elif ty!='string' and oty in STR and c!='psc_mod': print(f"{t}\tTYPE\t{c}\tseed={oty}({oml})\t2016={ty}")
        elif ty=='string' and ml and oml and ml!=oml and c!='psc_mod': print(f"{t}\tLEN\t{c}\tseed={oty}({oml})\t2016={ml}")
