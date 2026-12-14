/* Last successful DBCC CHECKDB and settings that are commonly left wrong. */
SELECT d.name                                               AS database_name,
       CAST(DATABASEPROPERTYEX(d.name, 'LastGoodCheckDbTime') AS DATETIME2(0)) AS last_good_checkdb,
       d.page_verify_option_desc                            AS page_verify,
       d.is_auto_shrink_on,
       d.is_auto_close_on,
       d.compatibility_level,
       d.is_query_store_on,
       d.log_reuse_wait_desc,
       CASE
         WHEN DATABASEPROPERTYEX(d.name, 'LastGoodCheckDbTime') IS NULL
           OR CAST(DATABASEPROPERTYEX(d.name, 'LastGoodCheckDbTime') AS DATETIME2) < DATEADD(DAY, -14, SYSDATETIME())
                                                         THEN 'CHECKDB OVERDUE'
         WHEN d.page_verify_option_desc <> 'CHECKSUM'    THEN 'PAGE_VERIFY SHOULD BE CHECKSUM'
         WHEN d.is_auto_shrink_on = 1                    THEN 'TURN OFF AUTO_SHRINK'
         WHEN d.is_auto_close_on = 1                     THEN 'TURN OFF AUTO_CLOSE'
         ELSE 'OK'
       END                                                  AS status
FROM sys.databases AS d
WHERE d.name <> 'tempdb' AND d.state_desc = 'ONLINE'
ORDER BY d.name;
