USE lmce_2016_step5_candidate;

SELECT 'screen design mappings', COUNT(*) FROM Screen_DesignObj
UNION ALL SELECT 'design variations', COUNT(*) FROM DesignObjVariation
UNION ALL SELECT 'variation parameters', COUNT(*) FROM DesignObjVariation_DesignObjParameter
UNION ALL SELECT 'template design mappings', COUNT(*) FROM DeviceTemplate_DesignObj
UNION ALL SELECT 'template media design mappings', COUNT(*) FROM DeviceTemplate_MediaType_DesignObj
UNION ALL SELECT 'template setup pages', COUNT(*) FROM DeviceTemplate_PageSetup;

SELECT 'screen or design object', COUNT(*) FROM Screen_DesignObj m
LEFT JOIN Screen s ON s.PK_Screen=m.FK_Screen
LEFT JOIN DesignObj d ON d.PK_DesignObj=m.FK_DesignObj
WHERE (m.FK_Screen>0 AND s.PK_Screen IS NULL)
   OR (m.FK_DesignObj>0 AND d.PK_DesignObj IS NULL)
UNION ALL SELECT 'screen UI or skin', COUNT(*) FROM Screen_DesignObj m
LEFT JOIN UI u ON u.PK_UI=m.FK_UI
LEFT JOIN Skin s ON s.PK_Skin=m.FK_Skin
WHERE (m.FK_UI>0 AND u.PK_UI IS NULL) OR (m.FK_Skin>0 AND s.PK_Skin IS NULL)
UNION ALL SELECT 'design variation parent', COUNT(*) FROM DesignObjVariation v
LEFT JOIN DesignObj d ON d.PK_DesignObj=v.FK_DesignObj
WHERE v.FK_DesignObj>0 AND d.PK_DesignObj IS NULL
UNION ALL SELECT 'variation parameter parent', COUNT(*) FROM DesignObjVariation_DesignObjParameter p
LEFT JOIN DesignObjVariation v ON v.PK_DesignObjVariation=p.FK_DesignObjVariation
WHERE p.FK_DesignObjVariation>0 AND v.PK_DesignObjVariation IS NULL
UNION ALL SELECT 'template design object', COUNT(*) FROM DeviceTemplate_DesignObj m
LEFT JOIN DesignObj d ON d.PK_DesignObj=m.FK_DesignObj
WHERE m.FK_DesignObj>0 AND d.PK_DesignObj IS NULL
UNION ALL SELECT 'template setup page', COUNT(*) FROM DeviceTemplate_PageSetup m
LEFT JOIN PageSetup p ON p.PK_PageSetup=m.FK_PageSetup
WHERE m.FK_PageSetup>0 AND p.PK_PageSetup IS NULL
UNION ALL SELECT 'template media screen or popup', COUNT(*) FROM DeviceTemplate_MediaType_DesignObj m
LEFT JOIN Screen s ON s.PK_Screen=m.FK_Screen
LEFT JOIN DesignObj d ON d.PK_DesignObj=m.FK_DesignObj_Popup
WHERE (m.FK_Screen>0 AND s.PK_Screen IS NULL)
   OR (m.FK_DesignObj_Popup>0 AND d.PK_DesignObj IS NULL)
UNION ALL SELECT 'setup page package', COUNT(*) FROM PageSetup u
LEFT JOIN Package p ON p.PK_Package=u.FK_Package
WHERE u.FK_Package>0 AND p.PK_Package IS NULL
UNION ALL SELECT 'quick-start template package', COUNT(*) FROM QuickStartTemplate t
LEFT JOIN Package p ON p.PK_Package=t.FK_Package
WHERE t.FK_Package>0 AND p.PK_Package IS NULL;
