/* Last backup of each type per database, flagging gaps against simple RPO targets:
   full older than 7 days, or no log backup in 1 hour for FULL recovery databases. */
WITH last_backup AS (
    SELECT database_name,
           MAX(CASE WHEN type = 'D' THEN backup_finish_date END) AS last_full,
           MAX(CASE WHEN type = 'I' THEN backup_finish_date END) AS last_diff,
           MAX(CASE WHEN type = 'L' THEN backup_finish_date END) AS last_log
    FROM msdb.dbo.backupset
    GROUP BY database_name
)
SELECT d.name                    AS database_name,
       d.recovery_model_desc     AS recovery_model,
       b.last_full,
       b.last_diff,
       b.last_log,
       CASE
         WHEN b.last_full IS NULL                                       THEN 'NO FULL BACKUP'
         WHEN b.last_full < DATEADD(DAY, -7, SYSDATETIME())             THEN 'FULL OLDER THAN 7 DAYS'
         WHEN d.recovery_model_desc = 'FULL'
          AND (b.last_log IS NULL OR b.last_log < DATEADD(HOUR, -1, SYSDATETIME())) THEN 'LOG BACKUP OVERDUE'
         ELSE 'OK'
       END                       AS status
FROM sys.databases AS d
LEFT JOIN last_backup AS b ON b.database_name = d.name
WHERE d.name <> 'tempdb' AND d.state_desc = 'ONLINE'
ORDER BY CASE WHEN b.last_full IS NULL THEN 0 ELSE 1 END, d.name;
