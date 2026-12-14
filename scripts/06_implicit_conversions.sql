/* Cached plans with CONVERT_IMPLICIT on a column: a classic cause of scans where a seek was expected
   (e.g. VARCHAR column compared with an NVARCHAR parameter). Scans only the 200 most expensive plans. */
WITH XMLNAMESPACES (DEFAULT 'http://schemas.microsoft.com/sqlserver/2004/07/showplan'),
top_plans AS (
    SELECT TOP (200) qs.plan_handle, qs.sql_handle, qs.total_logical_reads, qs.execution_count
    FROM sys.dm_exec_query_stats AS qs
    ORDER BY qs.total_logical_reads DESC
)
SELECT DISTINCT TOP (30)
       DB_NAME(st.dbid)                                   AS database_name,
       tp.total_logical_reads,
       tp.execution_count,
       c.value('(@Expression)[1]', 'nvarchar(400)')       AS convert_expression,
       LEFT(st.text, 300)                                 AS statement_text
FROM top_plans AS tp
CROSS APPLY sys.dm_exec_query_plan(tp.plan_handle) AS qp
CROSS APPLY sys.dm_exec_sql_text(tp.sql_handle) AS st
CROSS APPLY qp.query_plan.nodes('//PlanAffectingConvert') AS n(c)
WHERE c.value('(@ConvertIssue)[1]', 'nvarchar(50)') = 'Seek Plan'
ORDER BY tp.total_logical_reads DESC;
