/* Largest tables/indexes in the current database and their compression.
   Large, read-mostly, uncompressed objects are the best PAGE compression candidates.
   Estimate first:  EXEC sp_estimate_data_compression_savings 'schema', 'table', NULL, NULL, 'PAGE';
   Then rebuild with ONLINE = ON (Enterprise) or in a maintenance window. */
SELECT TOP (30)
       OBJECT_SCHEMA_NAME(p.object_id) + '.' + OBJECT_NAME(p.object_id)      AS table_name,
       ISNULL(i.name, '(heap)')                                              AS index_name,
       p.data_compression_desc                                               AS compression,
       SUM(p.rows)                                                           AS row_count,
       CAST(SUM(ps.used_page_count) * 8 / 1024.0 / 1024 AS DECIMAL(18,2))    AS size_gb,
       ISNULL(MAX(u.user_updates), 0)                                        AS writes,
       ISNULL(MAX(u.user_seeks + u.user_scans + u.user_lookups), 0)          AS reads
FROM sys.partitions AS p
JOIN sys.dm_db_partition_stats AS ps ON ps.partition_id = p.partition_id
JOIN sys.indexes AS i                ON i.object_id = p.object_id AND i.index_id = p.index_id
JOIN sys.objects AS o                ON o.object_id = p.object_id AND o.is_ms_shipped = 0
LEFT JOIN sys.dm_db_index_usage_stats AS u
       ON u.object_id = p.object_id AND u.index_id = p.index_id AND u.database_id = DB_ID()
GROUP BY p.object_id, i.name, p.data_compression_desc
ORDER BY size_gb DESC;
