/* Nonclustered indexes in the current database that are maintained (writes) but rarely read.
   Usage stats reset on restart: check sqlserver_uptime_days before dropping anything,
   and keep the CREATE script for rollback. */
SELECT TOP (50)
       DB_NAME()                                              AS database_name,
       OBJECT_SCHEMA_NAME(i.object_id) + '.' + OBJECT_NAME(i.object_id) AS table_name,
       i.name                                                 AS index_name,
       ISNULL(u.user_seeks + u.user_scans + u.user_lookups, 0) AS reads,
       ISNULL(u.user_updates, 0)                              AS writes,
       CAST(SUM(ps.used_page_count) * 8 / 1024.0 AS DECIMAL(18,1)) AS size_mb,
       DATEDIFF(DAY, (SELECT sqlserver_start_time FROM sys.dm_os_sys_info), SYSDATETIME()) AS sqlserver_uptime_days
FROM sys.indexes AS i
JOIN sys.objects AS o                 ON o.object_id = i.object_id AND o.is_ms_shipped = 0
JOIN sys.dm_db_partition_stats AS ps  ON ps.object_id = i.object_id AND ps.index_id = i.index_id
LEFT JOIN sys.dm_db_index_usage_stats AS u
       ON u.object_id = i.object_id AND u.index_id = i.index_id AND u.database_id = DB_ID()
WHERE i.type_desc = 'NONCLUSTERED'
  AND i.is_primary_key = 0
  AND i.is_unique_constraint = 0
GROUP BY i.object_id, i.name, u.user_seeks, u.user_scans, u.user_lookups, u.user_updates
HAVING ISNULL(u.user_seeks + u.user_scans + u.user_lookups, 0) < ISNULL(u.user_updates, 0) / 100 + 1
ORDER BY size_mb DESC;
