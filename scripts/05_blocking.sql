/* Current blocking: who is blocked, by whom, for how long and running what. */
SELECT r.session_id,
       r.blocking_session_id,
       r.wait_type,
       r.wait_time / 1000                     AS wait_s,
       DB_NAME(r.database_id)                 AS database_name,
       s.login_name,
       s.host_name,
       s.program_name,
       LEFT(t.text, 300)                      AS blocked_statement,
       LEFT(bt.text, 300)                     AS blocker_last_statement
FROM sys.dm_exec_requests AS r
JOIN sys.dm_exec_sessions AS s ON s.session_id = r.session_id
OUTER APPLY sys.dm_exec_sql_text(r.sql_handle) AS t
LEFT JOIN sys.dm_exec_connections AS bc ON bc.session_id = r.blocking_session_id
OUTER APPLY sys.dm_exec_sql_text(bc.most_recent_sql_handle) AS bt
WHERE r.blocking_session_id <> 0
ORDER BY r.wait_time DESC;
