"""Generate the 2016 definition overlay for a disposable build-seed clone.

Prerequisites are a cloned main_sqlcvs_utf8 under the fixed candidate name
and the selected DVD definition tables imported into lmce_2016_reference.
Run against MySQL without --force. No application or installer is started.
"""
import sys


CANDIDATE = "lmce_2016_step4_candidate"
REFERENCE = "lmce_2016_reference"

TABLES = (
    "Command", "CommandParameter", "Command_CommandParameter", "CommandCategory",
    "Event", "EventParameter", "Event_EventParameter", "EventCategory",
    "DeviceCategory", "DeviceData", "DataGrid", "Directory", "MediaType", "PnpProtocol",
    "Manufacturer", "InfraredGroup",
    "DeviceCommandGroup", "DeviceCommandGroup_Command",
    "Package", "Package_Source", "Package_Compat", "Package_Source_Compat",
    "Package_Package", "Package_Directory", "Package_Directory_File",
    "DeviceTemplate", "DeviceTemplate_AV", "DeviceTemplate_DSPMode", "DeviceTemplate_DesignObj",
    "DeviceTemplate_DeviceCategory_ControlledVia", "DeviceTemplate_DeviceCategory_ControlledVia_Pipe",
    "DeviceTemplate_DeviceCommandGroup", "DeviceTemplate_DeviceData",
    "DeviceTemplate_DeviceTemplate_ControlledVia", "DeviceTemplate_DeviceTemplate_ControlledVia_Pipe",
    "DeviceTemplate_DeviceTemplate_Related", "DeviceTemplate_Event", "DeviceTemplate_InfraredGroup",
    "DeviceTemplate_Input", "DeviceTemplate_MediaType", "DeviceTemplate_MediaType_DesignObj",
    "DeviceTemplate_Output", "DeviceTemplate_PageSetup",
)

# So far the candidate only carries the seed's UI definitions. Retain the
# complete archived UI links in the reference schema for the designer pass.
UI_REFERENCES = {
    "DeviceTemplate_DesignObj": {"FK_DesignObj": "DesignObj"},
    "DeviceTemplate_PageSetup": {"FK_PageSetup": "PageSetup"},
    "DeviceTemplate_MediaType_DesignObj": {
        "FK_Screen": "Screen", "FK_DesignObj_Popup": "DesignObj", "FK_Screen_FileList": "Screen",
        "FK_Screen_OSD": "Screen", "FK_Screen_Alt": "Screen", "FK_Screen_Alt_OSD": "Screen",
        "FK_Screen_OSD_Speed": "Screen", "FK_Screen_OSD_Track": "Screen", "FK_Skin": "Skin",
    },
}

TEMPLATE_COLUMNS = {
    "DeviceTemplate": ("PK_DeviceTemplate",),
    "DeviceTemplate_DeviceTemplate_ControlledVia": ("FK_DeviceTemplate", "FK_DeviceTemplate_ControlledVia"),
    "DeviceTemplate_DeviceTemplate_Related": ("FK_DeviceTemplate", "FK_DeviceTemplate_Related"),
}


if sys.argv[1:] == ["--tables"]:
    print("\n".join(TABLES))
    raise SystemExit
if sys.argv[1:]:
    raise SystemExit("Use --tables for the table list, or no arguments for the SQL")

print(f"USE {CANDIDATE};")
print("SET NAMES utf8;")
print("SET SESSION sql_mode='STRICT_ALL_TABLES,NO_ENGINE_SUBSTITUTION';")
print("START TRANSACTION;")
print("CREATE TEMPORARY TABLE template_maintainers AS "
      "SELECT PK_DeviceTemplate,FK_Users_Maintainer FROM main_sqlcvs_utf8.DeviceTemplate;")

for table in TABLES:
    conditions = []
    if table.startswith("DeviceTemplate") and not table.endswith(("_Pipe", "_MediaType_DesignObj")):
        for field in TEMPLATE_COLUMNS.get(table, ("FK_DeviceTemplate",)):
            # Preserve the existing virtual templates. Hold only the DVD's
            # additional negative-ID Weather template and its relationships.
            conditions.append(f"COALESCE(r.`{field}`,0) <> -112")
    for column, parent in UI_REFERENCES.get(table, {}).items():
        conditions.append(
            f"(COALESCE(r.`{column}`,0)=0 OR EXISTS "
            f"(SELECT 1 FROM `{parent}` p WHERE p.`PK_{parent}`=r.`{column}`))"
        )
    conditional = " WHERE " + " AND ".join(conditions) if conditions else ""
    print(f"DELETE FROM `{table}`;")
    print(f"INSERT INTO `{table}` SELECT r.* FROM {REFERENCE}.`{table}` r{conditional};")

print("UPDATE DeviceTemplate t LEFT JOIN template_maintainers m USING(PK_DeviceTemplate) "
      "SET t.FK_Users_Maintainer=COALESCE(m.FK_Users_Maintainer,DEFAULT(t.FK_Users_Maintainer));")
for table, parent, column in (
    ("DeviceTemplate_DeviceCategory_ControlledVia_Pipe",
     "DeviceTemplate_DeviceCategory_ControlledVia", "FK_DeviceTemplate_DeviceCategory_ControlledVia"),
    ("DeviceTemplate_DeviceTemplate_ControlledVia_Pipe",
     "DeviceTemplate_DeviceTemplate_ControlledVia", "FK_DeviceTemplate_DeviceTemplate_ControlledVia"),
    ("DeviceTemplate_MediaType_DesignObj", "DeviceTemplate_MediaType", "FK_DeviceTemplate_MediaType"),
):
    print(f"DELETE r FROM `{table}` r LEFT JOIN `{parent}` p "
          f"ON p.`PK_{parent}`=r.`{column}` WHERE p.`PK_{parent}` IS NULL;")
print("COMMIT;")
