"""Emit the 2016 designer overlay for a clone of the step 4b candidate."""
import sys


REFERENCE = "lmce_2016_ui_reference"
CANDIDATE = "lmce_2016_step5_candidate"

# 2016 psc_designer_tables plus static page, quick-start and criteria definitions.
TABLES = (
    "Array", "Button", "CommandGroup_D", "CommandGroup_D_Command",
    "CommandGroup_D_Command_CommandParameter", "DataGrid", "DesignObj",
    "DesignObjCategory", "DesignObjParameter", "DesignObjType",
    "DesignObjType_DesignObjParameter", "DesignObjVariation",
    "DesignObjVariation_DesignObj", "DesignObjVariation_DesignObjParameter",
    "DesignObjVariation_DesignObj_Skin_Language", "DesignObjVariation_Text",
    "DesignObjVariation_Text_Skin_Language", "DesignObjVariation_Zone",
    "Effect", "EffectType", "EffectType_Effect_Skin", "FloorplanObjectType",
    "FloorplanObjectType_Color", "FloorplanType", "Icon", "Language",
    "MediaType_DesignObj", "RemoteMapping", "Screen", "Screen_CommandParameter",
    "Screen_DesignObj", "Size", "Skin", "Style", "StyleVariation", "Text",
    "TextCategory", "Text_LS", "Text_LS_AltVersions", "UI", "Variable",
    "PageSetup", "QuickStartCategory", "QuickStartTemplate", "Template",
    "CriteriaList", "CriteriaList_CriteriaParmList", "CriteriaParmList",
)

RESTORE_LINKS = {
    "DeviceTemplate_DesignObj": ("FK_DeviceTemplate", "DeviceTemplate"),
    "DeviceTemplate_MediaType_DesignObj": ("FK_DeviceTemplate_MediaType", "DeviceTemplate_MediaType"),
    "DeviceTemplate_PageSetup": ("FK_DeviceTemplate", "DeviceTemplate"),
}

if sys.argv[1:] == ["--tables"]:
    print("\n".join(TABLES))
    raise SystemExit
if sys.argv[1:]:
    raise SystemExit("Use --tables for the archive list, or no arguments for the SQL")

print(f"USE {CANDIDATE};")
print("SET NAMES utf8;")
print("SET SESSION sql_mode='STRICT_ALL_TABLES,NO_ENGINE_SUBSTITUTION';")
print("START TRANSACTION;")
for table in TABLES:
    print(f"DELETE FROM `{table}`;")
    print(f"INSERT INTO `{table}` SELECT * FROM {REFERENCE}.`{table}`;")

for table, (foreign_key, parent) in RESTORE_LINKS.items():
    print(f"DELETE FROM `{table}`;")
    print(f"INSERT INTO `{table}` SELECT r.* FROM lmce_2016_reference.`{table}` r "
          f"JOIN `{parent}` p ON p.`PK_{parent}`=r.`{foreign_key}`;")
print("COMMIT;")
