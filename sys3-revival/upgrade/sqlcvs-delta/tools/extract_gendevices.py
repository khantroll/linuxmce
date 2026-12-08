# Extract command/event/devicedata facts from DCEGen output (src/Gen_Devices/*Base.h, 2016 commit ad6fca0e0c).
# Usage: extract_gendevices.py <dir of *Base.h> <defines-2016.tsv> <out.tsv>
# Output rows: kind  id  param_id  type  isout  source_file
#   cmdparam  <PK_Command> <PK_CommandParameter> <ParameterType> <IsOut>
#   evparam   <PK_Event>   <PK_EventParameter>   <ParameterType>
#   devdata   <PK_DeviceData> - <ParameterType>
#   cmd       <PK_Command> (command handled by some device; no params)
import sys, os, re, glob
src, defs, outp = sys.argv[1:4]
ids = {}
for l in open(defs, encoding="utf-8"):
    t, name, i = l.rstrip("\n").split("\t"); ids[name] = int(i)
T = {"string": 1, "int": 2, "bool": 3, "double": 8, "float": 8, "long": 2, "char": 5}
rows = set()
def tid(kind, c):
    n = kind + c + "_CONST"
    return ids.get(n)
for f in sorted(glob.glob(os.path.join(src, "*Base.h"))):
    fn = os.path.basename(f); txt = open(f, encoding="latin-1").read()
    # commands: split on case COMMAND_
    for m in re.finditer(r"case COMMAND_(\w+?)_CONST:(.*?)(?=case COMMAND_\w+_CONST:|default:|\Z)", txt, re.S):
        c = tid("COMMAND_", m.group(1)); body = m.group(2)
        if c is None: continue
        rows.add(("cmd", c, "", "", "", fn))
        ins = {}
        for pm in re.finditer(r"(string|int|bool|double|float|long|char\s*\*)\s*\w+\s*=\s*\(?\s*(?:(?:atoi|atof|atol)\()?\s*pMessage->m_map(Data_)?Parameters\[COMMANDPARAMETER_(\w+?)_CONST\]", body):
            ty = 5 if pm.group(2) else T[re.split(r'[\s*]',pm.group(1))[0]]
            ins[pm.group(3)] = ty
        outs = set(re.findall(r"pMessageOut->m_map(?:Data_)?Parameters\[COMMANDPARAMETER_(\w+?)_CONST\]", body))
        for p in set(ins) | outs:
            if p == "Repeat_Command": continue
            pid = tid("COMMANDPARAMETER_", p)
            if pid is None: continue
            rows.add(("cmdparam", c, pid, ins.get(p, ""), 1 if p in outs else 0, fn))
    # events: method signature + SendMessage list
    for m in re.finditer(r"virtual void (\w+)\(([^)]*)\)\s*\{\s*SendMessage\(new Message\((.*?)\)\);", txt, re.S):
        sig, body = m.group(2), m.group(3)
        em = re.search(r"EVENT_(\w+?)_CONST", body)
        if not em: continue
        e = tid("EVENT_", em.group(1))
        if e is None: continue
        argt = {}
        for a in [x.strip() for x in sig.split(",") if x.strip()]:
            parts = a.replace("*", " * ").split()
            argt[parts[-1]] = T.get(parts[0], 1) if parts[0] != "char" else 5
        rows.add(("ev", e, "", "", "", fn))
        for pm in re.finditer(r"EVENTPARAMETER_(\w+?)_CONST,\s*([^,]+?)(?:\.c_str\(\))?\s*(?:,|$)", body):
            pid = tid("EVENTPARAMETER_", pm.group(1))
            if pid is None: continue
            var = re.search(r"\b([sibfd][A-Z]\w*|p\w+)\b", pm.group(2))
            ty = argt.get(var.group(1), "") if var else ""
            rows.add(("evparam", e, pid, ty, "", fn))
    # device data getters
    for m in re.finditer(r"\b(string|int|bool|double|float|long)\s+Get_(\w+)\(\)\s*\{(.*?)\n\t\}", txt, re.S):
        dm = re.search(r"DEVICEDATA_(\w+?)_CONST", m.group(3))
        if not dm: continue
        d = tid("DEVICEDATA_", dm.group(1))
        if d is None: continue
        rows.add(("devdata", d, "", T[m.group(1)], "", fn))
with open(outp, "w", encoding="utf-8", newline="\n") as o:
    o.write("kind\tid\tparam_id\ttype\tisout\tsource\n")
    for r in sorted(rows, key=lambda r: (r[0], r[1], str(r[2]), r[5])):
        o.write("\t".join(map(str, r)) + "\n")
import collections
print(collections.Counter(r[0] for r in rows))
