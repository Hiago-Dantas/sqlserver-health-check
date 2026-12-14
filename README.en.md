# sqlserver-health-check

[🇧🇷 Português](README.md) · 🇺🇸 English

A set of **read-only T-SQL scripts** for a quick health check of a SQL Server instance, plus a Python runner that executes all of them and writes **one HTML report** highlighting what needs attention.

> Study project that collects the queries I use most as a DBA: finding where the server waits, finding the query that reads terabytes to return a few rows, and reviewing indexes, compression, backups and integrity.

## Scripts

| # | Script | Question it answers |
|---|---|---|
| 01 | `wait_stats` | Where does SQL Server spend time waiting? (I/O, CPU, locks, memory) |
| 02 | `top_queries_by_reads` | Which queries read the most pages? (index or rewrite candidates) |
| 03 | `missing_indexes` | Which indexes does the optimizer suggest? Includes a draft `CREATE INDEX` |
| 04 | `unused_indexes` | Which indexes only cost writes and are almost never read? |
| 05 | `blocking` | Who is blocking whom right now? |
| 06 | `implicit_conversions` | Which plans have a `CONVERT_IMPLICIT` preventing a seek? |
| 07 | `compression_candidates` | What are the largest objects and their current compression? |
| 08 | `backup_status` | Any database without a recent full backup or with an overdue log backup? |
| 09 | `integrity_and_settings` | When was the last good `CHECKDB`? `PAGE_VERIFY`, `AUTO_SHRINK`, Query Store |
| 10 | `file_space` | File sizes, percent autogrowth and free space on the volume |

Each script has a header comment explaining how to read the result and can be used alone in SSMS/Azure Data Studio.

## Runner (HTML report)

```bash
pip install -r requirements.txt
export MSSQL_CONN="DRIVER={ODBC Driver 18 for SQL Server};SERVER=localhost,1433;DATABASE=master;UID=user;PWD=password;TrustServerCertificate=yes"

python runner/health_check.py --database MyDb --out report.html
python runner/health_check.py --only 01,02,08          # only some scripts
```

Rows with a status such as `CHECKDB OVERDUE`, `LOG BACKUP OVERDUE` or `USE FIXED MB GROWTH` are highlighted in the report.

## Notes
- Everything reads DMVs and catalog views, but scripts 02 and 06 read the *plan cache*: on very busy servers, run them off-peak.
- Index usage and wait statistics **reset on restart**. Check `sqlserver_uptime_days` before dropping an index and keep the create script for rollback.
- Missing index suggestions are hints, not orders: merge similar suggestions and consider the write cost.

Works on SQL Server 2016 SP2 or later (tested on 2022).

## License
MIT
