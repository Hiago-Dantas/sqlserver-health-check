/* Data and log files: size, free space and autogrowth.
   Percent autogrowth on big files causes long, unpredictable growth events. */
SELECT DB_NAME(mf.database_id)                                          AS database_name,
       mf.type_desc                                                     AS file_type,
       mf.name                                                          AS logical_name,
       vs.volume_mount_point                                            AS volume,
       CAST(mf.size * 8 / 1024.0 AS DECIMAL(18,0))                      AS size_mb,
       CASE WHEN mf.is_percent_growth = 1 THEN CAST(mf.growth AS VARCHAR(10)) + ' %'
            ELSE CAST(mf.growth * 8 / 1024 AS VARCHAR(10)) + ' MB' END  AS autogrowth,
       CAST(vs.available_bytes / 1024.0 / 1024 / 1024 AS DECIMAL(18,1)) AS volume_free_gb,
       CASE WHEN mf.is_percent_growth = 1 AND mf.size * 8 / 1024 > 1024 THEN 'USE FIXED MB GROWTH'
            WHEN vs.available_bytes < 0.1 * vs.total_bytes             THEN 'VOLUME UNDER 10% FREE'
            ELSE 'OK' END                                               AS status
FROM sys.master_files AS mf
CROSS APPLY sys.dm_os_volume_stats(mf.database_id, mf.file_id) AS vs
ORDER BY size_mb DESC;
