# Extract the column layout of a sql2cpp-generated Table_X.cpp (LinuxMCE src/pluto_main).
# Output per column: table, position, column, C type, max string length, default, null-by-default.
# Position = index in row[] when the code reads "select * from X", so it is the required column order.
import re, sys

path = sys.argv[1]
src = open(path, encoding="latin-1").read().replace("\r", "")
t = re.search(r"Table_(\w+)\.cpp", path).group(1)

cols = {}
for m in re.finditer(r"pRow->m_(\w+) = [^;\n]*row\[(\d+)\]", src):
    cols.setdefault(int(m.group(2)), m.group(1))
for m in re.finditer(r"sscanf\(row\[(\d+)\], \"[^\"]*\", &\(pRow->m_(\w+)\)\)", src):
    cols.setdefault(int(m.group(1)), m.group(2))

types = {c: ty.strip() for ty, c in re.findall(r"\n([\w ]+?) Row_%s::(\w+)_get\(\)" % t, src)}
maxl = dict(re.findall(r"m_(\w+)\.c_str\(\), \(unsigned long\) min\(\(size_t\)(\d+)", src))

body = src[src.index("::SetDefaultValues()"):]
body = body[: body.index("\n}")]
defaults, nulls = {}, {}
for line in body.splitlines():
    line = line.strip()
    m = re.match(r"m_(\w+) = (.*);$", line)
    if m:
        defaults[m.group(1)] = m.group(2)
    m = re.match(r"is_null\[(\d+)\] = (\w+);$", line)
    if m:
        nulls[int(m.group(1))] = m.group(2)

for i in sorted(cols):
    c = cols[i]
    print("\t".join([t, str(i), c, types.get(c, "?"), maxl.get(c, ""), defaults.get(c, ""), nulls.get(i, "?")]))
