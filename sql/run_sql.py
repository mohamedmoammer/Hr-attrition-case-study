"""
Run the Task 7 SQL with no setup:  python run_sql.py

1. creates an in-memory SQLite database (SQLite ships with Python)
2. runs 01_create_and_load_tables.sql  (creates + fills the star-schema tables)
3. runs 02_attrition_by_department_jobrole.sql and prints the result
"""
import re
import sqlite3
from pathlib import Path

HERE = Path(__file__).resolve().parent


def statements(file_name):
    text = re.sub(r"/\*.*?\*/", "", (HERE / file_name).read_text(encoding="utf-8"), flags=re.S)
    text = re.sub(r"--[^\n]*", "", text)
    return [s.strip() for s in text.split(";") if s.strip()]


db = sqlite3.connect(":memory:")
for stmt in statements("01_create_and_load_tables.sql"):
    db.execute(stmt)
for table in ("DimDepartment", "DimJobRole", "FactEmployee"):
    print(f"{table:<14} {db.execute(f'SELECT COUNT(*) FROM {table}').fetchone()[0]:>5} rows")

query = statements("02_attrition_by_department_jobrole.sql")[0]
cursor = db.execute(query)
columns = [c[0] for c in cursor.description]
result = cursor.fetchall()
widths = [max(len(str(x)) for x in [col] + [r[i] for r in result]) for i, col in enumerate(columns)]

print("\nQUERY RESULT\n")
print("  ".join(col.ljust(w) for col, w in zip(columns, widths)))
print("  ".join("-" * w for w in widths))
for r in result:
    print("  ".join(str(v).ljust(w) for v, w in zip(r, widths)))
print(f"\n{len(result)} rows")
