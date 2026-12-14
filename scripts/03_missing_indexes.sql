/* Index suggestions from the optimizer, ranked by estimated benefit.
   Treat them as hints: merge similar suggestions and check write cost before creating. */
SELECT TOP (25)
       DB_NAME(d.database_id)                                                      AS database_name,
       d.statement                                                                 AS table_name,
       CAST(s.avg_total_user_cost * s.avg_user_impact * (s.user_seeks + s.user_scans) AS DECIMAL(18,0)) AS benefit_score,
       s.user_seeks,
       s.user_scans,
       s.avg_user_impact                                                           AS est_improvement_pct,
       d.equality_columns,
       d.inequality_columns,
       d.included_columns,
       'CREATE INDEX IX_' + REPLACE(REPLACE(REPLACE(PARSENAME(d.statement, 1), '[', ''), ']', ''), ' ', '')
         + '_' + CAST(d.index_handle AS VARCHAR(10)) + ' ON ' + d.statement
         + ' (' + ISNULL(d.equality_columns, '')
         + CASE WHEN d.equality_columns IS NOT NULL AND d.inequality_columns IS NOT NULL THEN ', ' ELSE '' END
         + ISNULL(d.inequality_columns, '') + ')'
         + ISNULL(' INCLUDE (' + d.included_columns + ')', '')
         + ' WITH (ONLINE = OFF, DATA_COMPRESSION = PAGE);'                         AS create_statement_draft
FROM sys.dm_db_missing_index_details AS d
JOIN sys.dm_db_missing_index_groups AS g        ON g.index_handle = d.index_handle
JOIN sys.dm_db_missing_index_group_stats AS s   ON s.group_handle = g.index_group_handle
ORDER BY benefit_score DESC;
