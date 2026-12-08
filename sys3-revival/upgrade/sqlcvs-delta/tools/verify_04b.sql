USE lmce_2016_step4_candidate;

SELECT 'Templates', COUNT(*) FROM DeviceTemplate
UNION ALL SELECT 'Packages', COUNT(*) FROM Package
UNION ALL SELECT 'Package sources', COUNT(*) FROM Package_Source
UNION ALL SELECT 'Package dependencies', COUNT(*) FROM Package_Package;

SELECT 'Template category', COUNT(*) FROM DeviceTemplate t
LEFT JOIN DeviceCategory c ON c.PK_DeviceCategory=t.FK_DeviceCategory
WHERE t.FK_DeviceCategory>0 AND c.PK_DeviceCategory IS NULL
UNION ALL SELECT 'Template manufacturer', COUNT(*) FROM DeviceTemplate t
LEFT JOIN Manufacturer m ON m.PK_Manufacturer=t.FK_Manufacturer
WHERE t.FK_Manufacturer>0 AND m.PK_Manufacturer IS NULL
UNION ALL SELECT 'Template package', COUNT(*) FROM DeviceTemplate t
LEFT JOIN Package p ON p.PK_Package=t.FK_Package
WHERE t.FK_Package>0 AND p.PK_Package IS NULL
UNION ALL SELECT 'Template IR group', COUNT(*) FROM DeviceTemplate t
LEFT JOIN InfraredGroup p ON p.PK_InfraredGroup=t.FK_InfraredGroup
WHERE t.FK_InfraredGroup>0 AND p.PK_InfraredGroup IS NULL
UNION ALL SELECT 'Template command group', COUNT(*) FROM DeviceTemplate_DeviceCommandGroup r
LEFT JOIN DeviceTemplate t ON t.PK_DeviceTemplate=r.FK_DeviceTemplate
LEFT JOIN DeviceCommandGroup g ON g.PK_DeviceCommandGroup=r.FK_DeviceCommandGroup
WHERE t.PK_DeviceTemplate IS NULL OR g.PK_DeviceCommandGroup IS NULL
UNION ALL SELECT 'Template data', COUNT(*) FROM DeviceTemplate_DeviceData r
LEFT JOIN DeviceTemplate t ON t.PK_DeviceTemplate=r.FK_DeviceTemplate
LEFT JOIN DeviceData d ON d.PK_DeviceData=r.FK_DeviceData
WHERE t.PK_DeviceTemplate IS NULL OR d.PK_DeviceData IS NULL
UNION ALL SELECT 'Template events', COUNT(*) FROM DeviceTemplate_Event r
LEFT JOIN DeviceTemplate t ON t.PK_DeviceTemplate=r.FK_DeviceTemplate
LEFT JOIN Event e ON e.PK_Event=r.FK_Event
WHERE t.PK_DeviceTemplate IS NULL OR e.PK_Event IS NULL
UNION ALL SELECT 'Package source owner or repository',COUNT(*) FROM Package_Source s
LEFT JOIN Package p ON p.PK_Package=s.FK_Package
LEFT JOIN RepositorySource r ON r.PK_RepositorySource=s.FK_RepositorySource
WHERE p.PK_Package IS NULL OR r.PK_RepositorySource IS NULL
UNION ALL SELECT 'Package source compatibility',COUNT(*) FROM Package_Source_Compat c
LEFT JOIN Package_Source s ON s.PK_Package_Source=c.FK_Package_Source
WHERE s.PK_Package_Source IS NULL
UNION ALL SELECT 'Package directory file',COUNT(*) FROM Package_Directory_File f
LEFT JOIN Package_Directory d ON d.PK_Package_Directory=f.FK_Package_Directory
WHERE d.PK_Package_Directory IS NULL
UNION ALL SELECT 'Package dependency',COUNT(*) FROM Package_Package d
LEFT JOIN Package p ON p.PK_Package=d.FK_Package
LEFT JOIN Package child ON child.PK_Package=d.FK_Package_DependsOn
WHERE p.PK_Package IS NULL OR child.PK_Package IS NULL;

SELECT DISTINCT src.Name FROM Package_Source src
JOIN Package_Source_Compat c ON c.FK_Package_Source=src.PK_Package_Source
JOIN Distro d ON d.PK_Distro=21
WHERE src.FK_RepositorySource=25
AND (c.FK_Distro=d.PK_Distro OR c.FK_Distro IS NULL)
AND (c.FK_OperatingSystem=d.FK_OperatingSystem OR c.FK_OperatingSystem IS NULL)
AND EXISTS (
    SELECT 1 FROM Package_Compat p WHERE p.FK_Package=src.FK_Package
    AND (p.FK_Distro=d.PK_Distro OR p.FK_Distro IS NULL)
    AND (p.FK_OperatingSystem=d.FK_OperatingSystem OR p.FK_OperatingSystem IS NULL)
)
AND src.Name IN ('lmce-core','lmce-disked-md-base','lmce-hybrid-installer',
                'pluto-dcerouter','pluto-mythtv-player','pluto-mythtv-plugin')
ORDER BY src.Name;
