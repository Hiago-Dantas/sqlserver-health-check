/* Queries in the plan cache that read the most pages.
   A query reading terabytes to return a few rows usually needs an index or a rewrite. */
SELECT TOP (20)
       DB_NAME(st.dbid)                                                   AS database_name,
       qs.execution_count,
       qs.total_logical_reads,
       qs.total_logical_reads / NULLIF(qs.execution_count, 0)             AS avg_logical_reads,
       CAST(qs.total_logical_reads * 8 / 1024.0 / 1024 AS DECIMAL(18,1))  AS total_read_gb,
       qs.total_worker_time / 1000 / NULLIF(qs.execution_count, 0)        AS avg_cpu_ms,
       qs.total_elapsed_time / 1000 / NULLIF(qs.execution_count, 0)       AS avg_duration_ms,
       qs.last_execution_time,
       LEFT(SUBSTRING(st.text, qs.statement_start_offset / 2 + 1,
            (CASE qs.statement_end_offset WHEN -1 THEN DATALENGTH(st.text)
                  ELSE qs.statement_end_offset END - qs.statement_start_offset) / 2 + 1), 300) AS statement_text
FROM sys.dm_exec_query_stats AS qs
CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) AS st
ORDER BY qs.total_logical_reads DESC;
