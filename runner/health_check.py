"""Run every script in ../scripts against a SQL Server and write a single HTML report.

Usage:
    export MSSQL_CONN="DRIVER={ODBC Driver 18 for SQL Server};SERVER=localhost,1433;DATABASE=master;UID=...;PWD=...;TrustServerCertificate=yes"
    python runner/health_check.py --database MyDb --out report.html

Read-only: the scripts only query DMVs and catalog views.
"""
from __future__ import annotations

import argparse
import html
import os
import sys
from datetime import datetime
from pathlib import Path

import pyodbc

SCRIPTS = Path(__file__).resolve().parent.parent / "scripts"
ALERT_WORDS = ("OVERDUE", "NO FULL", "OLDER", "SHOULD", "TURN OFF", "USE FIXED", "UNDER")

CSS = """
body{font-family:system-ui,sans-serif;margin:2rem;color:#1f2933}
h1{margin-bottom:0} .meta{color:#616e7c;margin-bottom:2rem}
h2{margin-top:2.5rem;border-bottom:2px solid #e4e7eb;padding-bottom:.3rem}
.desc{color:#52606d;white-space:pre-line;font-size:.9rem}
table{border-collapse:collapse;font-size:.82rem;width:100%;margin-top:.5rem}
th,td{border:1px solid #e4e7eb;padding:.35rem .5rem;text-align:left;vertical-align:top}
th{background:#f5f7fa} tr.alert td{background:#fff1f0} .err{color:#b42318}
"""


def description(sql: str) -> str:
    sql = sql.strip()
    return sql[2 : sql.index("*/")].strip() if sql.startswith("/*") else ""


def run_script(cursor, sql: str) -> tuple[list[str], list[tuple]]:
    cursor.execute(sql)
    while cursor.description is None and cursor.nextset():
        pass
    if cursor.description is None:
        return [], []
    return [c[0] for c in cursor.description], cursor.fetchall()


def render_table(columns: list[str], rows: list[tuple]) -> str:
    if not rows:
        return "<p><em>No rows.</em></p>"
    head = "".join(f"<th>{html.escape(c)}</th>" for c in columns)
    body = []
    for row in rows:
        alert = any(isinstance(v, str) and v.startswith(ALERT_WORDS) for v in row)
        cells = "".join(f"<td>{'' if v is None else html.escape(str(v))}</td>" for v in row)
        body.append(f"<tr class='{'alert' if alert else ''}'>{cells}</tr>")
    return f"<table><thead><tr>{head}</tr></thead><tbody>{''.join(body)}</tbody></table>"


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--database", default="master", help="Database for the per-database scripts (indexes, compression)")
    p.add_argument("--out", default="health_check.html")
    p.add_argument("--only", help="Comma separated script prefixes, e.g. 01,08")
    args = p.parse_args()

    conn_str = os.environ.get("MSSQL_CONN")
    if not conn_str:
        print("Set MSSQL_CONN with an ODBC connection string.", file=sys.stderr)
        return 2

    conn = pyodbc.connect(conn_str, autocommit=True, timeout=15)
    cursor = conn.cursor()
    cursor.execute(f"USE [{args.database.replace(']', ']]')}]")
    server = cursor.execute("SELECT @@SERVERNAME, CAST(SERVERPROPERTY('ProductVersion') AS varchar(30))").fetchone()

    wanted = [x.strip() for x in args.only.split(",")] if args.only else None
    sections = []
    for script in sorted(SCRIPTS.glob("*.sql")):
        if wanted and not script.name.startswith(tuple(wanted)):
            continue
        sql = script.read_text(encoding="utf-8")
        title = script.stem.split("_", 1)[1].replace("_", " ").capitalize()
        try:
            columns, rows = run_script(cursor, sql)
            content = render_table(columns, rows)
            print(f"[ok]   {script.name}: {len(rows)} rows")
        except pyodbc.Error as exc:
            content = f"<p class='err'>{html.escape(str(exc))}</p>"
            print(f"[fail] {script.name}: {exc}", file=sys.stderr)
        sections.append(f"<h2>{html.escape(title)}</h2><p class='desc'>{html.escape(description(sql))}</p>{content}")

    page = (
        f"<!DOCTYPE html><html><head><meta charset='utf-8'><title>SQL Server health check</title>"
        f"<style>{CSS}</style></head><body><h1>SQL Server health check</h1>"
        f"<p class='meta'>{html.escape(str(server[0]))} · version {server[1]} · database {html.escape(args.database)}"
        f" · {datetime.now():%Y-%m-%d %H:%M}</p>{''.join(sections)}</body></html>"
    )
    Path(args.out).write_text(page, encoding="utf-8")
    print(f"Report written to {args.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
