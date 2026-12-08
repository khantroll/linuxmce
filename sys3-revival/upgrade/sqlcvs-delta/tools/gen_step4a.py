# Generate sqlcvs-delta/04a-dictionary-rows.sql: the "dictionary" rows that the 2016 (ad6fca0e0c) pluto_main
# Define headers reference but the 10.04 seed lacks (Command, CommandParameter, Event, EventParameter,
# DeviceData, MediaType, DeviceCategory, PnpProtocol, DataGrid, Directory) plus their parameter links.
# Inputs: gendevices-2016.tsv (extract_gendevices.py output: links/types from 2016 Gen_Devices *Base.h),
#         defines-2016.tsv (table, CONST name, id).
# Every Description is chosen so sql2cpp regenerates exactly the 2016 constant (checked below, aborts if not).
# Values not proven by 2016 headers/source are marked "inferred" in the review TSV.
# Usage: gen_step4a.py gendevices-2016.tsv defines-2016.tsv seed-desc.tsv out.sql review.tsv
import io
import sys
from pathlib import Path

gd_f, defs_f, seed_f, out_f, rev_f = sys.argv[1:]

def valid_cpp(s):
    s = s.strip(" ")
    for a, b in [(" ","_"),(":","_"),("=","_"),(",","_"),("@","_"),("-",""),("/",""),("#","Num"),("*",""),("$",""),
                 (".",""),('"',""),("(","_"),(")","_"),("?","_"),("!","_"),("<","_"),(">",""),("__","_"),("__","_"),
                 ("%",""),("&",""),("+",""),("'","")]:
        s = s.replace(a, b)
    return s.strip("_")

def q(v):
    if v is None: return "NULL"
    if isinstance(v, int): return str(v)
    return "'" + v.replace("\\", "\\\\").replace("'", "\\'") + "'"

d16 = {}
for l in open(defs_f, encoding="utf-8"):
    t, name, i = l.rstrip("\n").split("\t")
    d16[(t, int(i))] = name[len(t.upper()) + 1:-len("_CONST")]

# psc_id counters: current MAX(psc_id) on the build VM after step 3 (2026-12-08)
PSC = {"Command": 1121, "CommandParameter": 283, "Event": 93, "EventParameter": 75, "DeviceData": 305,
       "MediaType": 57, "DeviceCategory": 143, "PnpProtocol": 5, "DataGrid": 104, "Directory": 10,
       "Command_CommandParameter": 959, "Event_EventParameter": 190}
def psc(t):
    PSC[t] += 1; return PSC[t]

review = []
def rv(table, key, field, value, basis): review.append((table, str(key), field, str(value), basis))

# ---- Commands: id -> (Description, FK_CommandCategory, AVCommand, Comments, basis)
H = "2016 header doc"
IR = (43, 1)  # AV > Misc, AVCommand=1 (matches existing IR/button commands)
CMD = {
 1115: ("Hue", 26, 0, None, "inferred cat (Lighting)"),
 1116: ("Get Weather Text", 36, 0, "Get one of the pieces of Accumulated weather texts.", H + "; cat inferred (Climate)"),
 1117: ("Get Weather Value", 36, 0, "Get one of the pieces of Accumulated weather values.", H + "; cat inferred (Climate)"),
 1118: ("Phone to Baby Monitor", 45, 0, "Speak in House, except PK_Device is unmated, while all the other SimplePhones are muted.", H + "; cat inferred (Telecom>Phone)"),
 1119: ("Bind Keypad", 1, 0, "Used on Remotes that have keypads to update the Keypad overlay, if available.", H + "; cat inferred (Orbiter)"),
 1143: ("Bluetooth Pair Device", 40, 0, "Pair Bluetooth Device to Media Director", H + "; cat inferred (Bluetooth)"),
 1144: ("Bluetooth Connect Device", 40, 0, "Connect Bluetooth Device to Media Director kernel.", H + "; cat inferred (Bluetooth)"),
 1145: ("Bluetooth Disconnect Device", 40, 0, "Disconnect Bluetooth Device from Media Director kernel", H + "; cat inferred (Bluetooth)"),
 1156: ("Start Egg Timer", 7, 0, "Start egg timer and send ON to device in question.", H + "; cat inferred (General)"),
 1157: ("Cancel Egg Timer", 7, 0, "Manually stop egg timer", H + " (doc says #1147, define says 1157); cat inferred (General)"),
 1158: ("Swap Media", 9, 0, "Swap media in a given slot.", H + "; cat = same as 982 Set Game Options (DCE Players)"),
 1159: ("Assign Access Token", 7, 0, None, "inferred desc+cat; no 2016 user found"),
}
for i, d in [(1120,"Top Menu"),(1121,"PopUp Menu"),(1122,"Start"),(1124,"PS Playstation"),(1125,"L1"),(1126,"L2"),
             (1127,"L3"),(1128,"R1"),(1129,"R2"),(1130,"R3"),(1131,"Circle"),(1132,"Triangle"),(1133,"Square"),
             (1134,"X"),(1135,"PIP Toggle"),(1136,"Search"),(1137,"Function"),(1138,"Submenu")]:
    CMD[i] = (d, IR[0], IR[1], None, "inferred desc from define; cat AV>Misc AVCommand=1 like other IR buttons")
for i, d in [(1139,"HDMI 5"),(1140,"HDMI 6"),(1141,"Amazon"),(1142,"Smart Apps")]:
    CMD[i] = (d, 22, 1, None, "inferred desc from define; cat Inputs AVCommand=1 like HDMI 4 / Netflix")

CP = {286: ("Hue", 2), 287: ("Saturation", 2), 288: ("From", 1), 289: ("SendOFF", 3),
      290: ("VerifyStateDeviceID", 2), 291: ("Slot", 1)}  # types from Base.h reads

# ---- Command_CommandParameter link descriptions from 2016 header docs (None if unknown)
CCP_DESC = {
 (1116,4): "Assign Requested Text to this Orbiter Variable", (1116,19): "The Requested Weather Text given Name",
 (1116,50): 'Name of Weather Text Parameter to Return, e.g. "current_temp"',
 (1117,4): "Orbiter Variable # to set.", (1117,48): "The returned integer value",
 (1117,50): 'The name of the Weather value to return, e.g. "temp_current"',
 (1118,2): "If not 0, this is presumed to be a device associated with a phone number, such a mobile orbiter or a phone extension, and which will be patched in.",
 (1118,75): "If specified this is the number that will be patched in and PK_Device will be ignored.",
 (1118,103): "The list of speakerphone type devices to broadcast the voice through.  If this and  PK_Device_Related are not specified all devices are assumed.  If specified this overrides PK_Device_Related",
 (1119,3): "The designobj of the keypad overlay.", (1119,45): "The Entertainment area of the stream.",
 (1143,47): "Bluetooth MAC Address", (1144,47): "Bluetooth MAC Address", (1145,47): "Bluetooth MAC Address",
 (1156,124): "Device to send the ON command and to setup the egg timer.",
 (1156,182): "Time before the OFF command is set to the device in question.",
 (1156,290): "Device ID to verify for state tripped upon end of timer. If tripped, the timer be extended.",
 (1157,124): "Device ID with associated egg timer", (1157,289): "Do send the off command to the designated device.",
 (1158,291): "Game Player slot to swap Filename into.",
}

EV = {  # id -> (Description (<=25 chars, as 2016 truncated it), FK_EventCategory)
 91: ("Outside Temp Changed", 10), 92: ("Outside Condition Changed", 10), 93: ("Outside Humidity Changed", 10),
 94: ("Outside Pressure Changed", 10), 95: ("Outside Wind Speed Change", 10), 96: ("Outside Wind Direction Ch", 10),
 97: ("Outside Visibility Change", 10), 98: ("Outside Feels Like Change", 10), 99: ("Radar Images Changed", 10),
 100: ("Battery Level Changed", 8), 101: ("Subtitle Track Changed", 2), 102: ("Audio Track Changed", 2),
 103: ("Video Track Changed", 2)}
EP = {76: ("Language", 1)}

DD = {  # id -> (Description, FK_ParameterType, basis)
 310: ("Sampling Rate", 2, "inferred type"), 311: ("Channel Left", 1, "inferred type"),
 312: ("Channel Right", 1, "inferred type"), 313: ("Firmware", 1, "inferred type"),
 314: ("Ignore Video Pipes", 3, "Base.h"), 315: ("PK_Device Phone Baby Monitor", 2, "Base.h"),
 316: ("Polling Enabled", 3, "Base.h"), 317: ("Debug", 3, "inferred type"), 318: ("Token", 1, "Base.h"),
 319: ("WIFIConfig", 1, "inferred type"), 320: ("DHCP6 data", 1, "inferred type"),
 321: ("SSLProxyPort", 2, "inferred type"), 322: ("Use as mountpoint on Userspace", 3, "inferred type"),
 323: ("Disks", 1, "Base.h"), 324: ("Number of jobs", 2, "RegenOrbiterOnTheFly.sh numeric use")}

MT = {  # id -> (Description, DCEAware, IsExternalTransmission)
 61: ("LinuxMCE AirPlay video", 1, 1), 62: ("LinuxMCE AirPlay photos", 1, 1), 63: ("LinuxMCE YouTube", 1, 1),
 64: ("Internet Media", 0, 1), 65: ("LinuxMCE Amiga", 1, 0), 66: ("Network Media", 0, 1),
 67: ("XBOX 360", 0, 0), 68: ("PVR", 0, 1), 69: ("Playstation", 0, 0), 70: ("LinuxMCE TI-99/4A", 1, 0)}

DC = {  # id -> (Description, parent, IsAV)
 185: ("Game Consoles", 76, 1), 186: ("Weather PlugIns", 9, 0), 187: ("Weather Stations", 72, 0),
 188: ("Energy Meter", 72, 0), 189: ("CEC Remote Controls", 117, 0), 190: ("printers", 57, 0),
 191: ("Network shared", 190, 0)}

# ---------------------------------------------------------------- generation
gd = [l.rstrip("\n").split("\t") for l in open(gd_f, encoding="utf-8")][1:]
ccp, eep = {}, {}
for r in gd:
    if r[0] == "cmdparam": ccp.setdefault((int(r[1]), int(r[2])), (int(r[3]), int(r[4])))
    if r[0] == "evparam": eep.setdefault((int(r[1]), int(r[2])), int(r[3]))

errors = []
def check(table, i, desc):
    want = d16.get((table, i))
    if want is None: errors.append(f"{table} {i}: not in 2016 defines")
    elif valid_cpp(desc) != want: errors.append(f"{table} {i}: '{desc}' -> {valid_cpp(desc)} != {want}")

o = io.StringIO()
w = o.write
w("-- sqlcvs-delta step 4a: dictionary rows referenced by the 2016 (ad6fca0e0c) pluto_main defines.\n"
  "-- Generated by scripts-sql/gen_step4a.py. Explicit PKs = 2016 IDs; psc_id continues after the seed's MAX(psc_id).\n"
  "-- Review sheet: 04a-dictionary-rows-review.tsv (inferred values are flagged there).\n"
  "SET NAMES utf8;\nSET SESSION sql_mode='STRICT_ALL_TABLES,NO_ENGINE_SUBSTITUTION';\nSTART TRANSACTION;\n\n")

w("-- CommandParameter\n")
for i, (d, t) in sorted(CP.items()):
    check("CommandParameter", i, d)
    w(f"INSERT INTO CommandParameter (PK_CommandParameter,Description,`Define`,FK_ParameterType,psc_id) VALUES ({i},{q(d)},'',{t},{psc('CommandParameter')});\n")
    rv("CommandParameter", i, "Description/type", f"{d}/{t}", "Base.h read type")

w("\n-- Command\n")
for i, (d, cat, av, com, basis) in sorted(CMD.items()):
    check("Command", i, d)
    w(f"INSERT INTO Command (PK_Command,Description,FK_CommandCategory,AVCommand,Comments,Log,psc_id) VALUES "
      f"({i},{q(d)},{cat},{av},{q(com)},1,{psc('Command')});\n")
    rv("Command", i, "Description/cat/AV", f"{d}/{cat}/{av}", basis)

w("\n-- Command_CommandParameter (new commands + links 2016 added to existing commands)\n")
for (c, p), (t, isout) in sorted(ccp.items()):
    if c in CMD or (c, p) in [(1075,288),(185,10),(248,2),(248,5),(550,202),(641,8),(975,9),(982,219)]:
        w(f"INSERT INTO Command_CommandParameter (FK_Command,FK_CommandParameter,Description,IsOut,psc_id) VALUES "
          f"({c},{p},{q(CCP_DESC.get((c,p)))},{isout},{psc('Command_CommandParameter')});\n")
        rv("Command_CommandParameter", f"{c}/{p}", "IsOut", isout, "Base.h")

w("\n-- 2016 renamed Command 984 'HDMI1' -> 'HDMI 1' (define COMMAND_HDMI_1_CONST)\n")
check("Command", 984, "HDMI 1")
w("UPDATE Command SET Description='HDMI 1' WHERE PK_Command=984 AND Description='HDMI1';\n")
rv("Command", 984, "Description", "HDMI 1", "2016 define HDMI_1")

w("\n-- EventParameter\n")
for i, (d, t) in sorted(EP.items()):
    check("EventParameter", i, d)
    w(f"INSERT INTO EventParameter (PK_EventParameter,Description,`Define`,FK_ParameterType,psc_id) VALUES ({i},{q(d)},'',{t},{psc('EventParameter')});\n")
    rv("EventParameter", i, "Description/type", f"{d}/{t}", "Base.h")

w("\n-- Event\n")
for i, (d, cat) in sorted(EV.items()):
    assert len(d) <= 25, d
    check("Event", i, d)
    w(f"INSERT INTO Event (PK_Event,FK_EventCategory,Description,Log,psc_id) VALUES ({i},{cat},{q(d)},1,{psc('Event')});\n")
    rv("Event", i, "Description/cat", f"{d}/{cat}", "desc from define (25-char limit); cat inferred" + ("; not in any 2016 header" if i in (99,100) else ""))

w("\n-- Event_EventParameter\n")
for (e, p), t in sorted(eep.items()):
    if e in EV:
        w(f"INSERT INTO Event_EventParameter (FK_Event,FK_EventParameter,Description,psc_id) VALUES ({e},{p},NULL,{psc('Event_EventParameter')});\n")
        rv("Event_EventParameter", f"{e}/{p}", "link", "", "Base.h")

w("\n-- DeviceData\n")
for i, (d, t, basis) in sorted(DD.items()):
    check("DeviceData", i, d)
    w(f"INSERT INTO DeviceData (PK_DeviceData,Description,`Define`,FK_ParameterType,psc_id) VALUES ({i},{q(d)},'',{t},{psc('DeviceData')});\n")
    rv("DeviceData", i, "Description/type", f"{d}/{t}", basis)

w("\n-- MediaType (Define column carries the sql2cpp name, like existing rows)\n")
for i, (d, dce, ext) in sorted(MT.items()):
    df = d16[("MediaType", i)]
    # The seed uses an empty subdirectory for AirPlay audio, Hulu, game systems,
    # and external sources. Carry that convention until runtime data is recovered.
    check("MediaType", i, df)
    w(f"INSERT INTO MediaType (PK_MediaType,`Define`,Description,DCEAware,IsExternalTransmission,CanBookmark,Subdirectory,psc_id) VALUES "
      f"({i},{q(df)},{q(d)},{dce},{ext},0,'',{psc('MediaType')});\n")
    rv("MediaType", i, "Define/Description/DCEAware/IsExtTx", f"{df}/{d}/{dce}/{ext}", "Define from 2016; other values inferred; empty Subdirectory follows seed stream/console rows")

w("\n-- DeviceCategory\n")
for i, (d, par, av) in sorted(DC.items()):
    check("DeviceCategory", i, d)
    w(f"INSERT INTO DeviceCategory (PK_DeviceCategory,FK_DeviceCategory_Parent,Description,IsAV,psc_id) VALUES "
      f"({i},{par},{q(d)},{av},{psc('DeviceCategory')});\n")
    rv("DeviceCategory", i, "Description/parent/IsAV", f"{d}/{par}/{av}", "desc from define; parent+IsAV inferred")

w("\n-- PnpProtocol, DataGrid, Directory\n")
for t, i, d in [("PnpProtocol", 6, "Interactor"), ("DataGrid", 105, "Swap Disks"), ("Directory", 11, "xml")]:
    check(t, i, d)
    w(f"INSERT INTO {t} (PK_{t},Description,psc_id) VALUES ({i},{q(d)},{psc(t)});\n")
    rv(t, i, "Description", d, "desc from define")

w("\nCOMMIT;\n")
# Coverage must match the difference between the 2016 reference and the seed.
want = {k for k in d16 if k[0] in ("Command","CommandParameter","Event","EventParameter","DeviceData","MediaType",
                                     "DeviceCategory","PnpProtocol","DataGrid","Directory")}
have = ({("Command",i) for i in CMD} | {("CommandParameter",i) for i in CP} | {("Event",i) for i in EV} |
        {("EventParameter",i) for i in EP} | {("DeviceData",i) for i in DD} | {("MediaType",i) for i in MT} |
        {("DeviceCategory",i) for i in DC} | {("PnpProtocol",6),("DataGrid",105),("Directory",11)})
with open(seed_f, encoding="utf-8") as seed:
    seed_ids = {(parts[0], int(parts[1])) for line in seed if (parts := line.split("\t", 2))}
missing = want - seed_ids
if have != missing:
    errors.append(f"Missing generated IDs: {sorted(missing - have)}")
    errors.append(f"Unexpected generated IDs: {sorted(have - missing)}")
if errors:
    print("\n".join(errors)); sys.exit(1)

Path(out_f).write_text(o.getvalue(), encoding="utf-8", newline="\n")
with open(rev_f, "w", encoding="utf-8", newline="\n") as f:
    f.write("table\tkey\tfield\tvalue\tbasis\n")
    for r in review:
        f.write("\t".join(r) + "\n")
print(f"{len(have)} dictionary IDs; {len(review) - len(have) - 1} parameter links; 1 command rename")
