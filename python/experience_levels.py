"""
Task 8 - Classify employees into experience levels by TotalWorkingYears:
    Junior  : < 5 years
    Mid     : 5 - 9 years
    Senior  : 10+ years
and show a summary table: ExperienceLevel | EmployeeCount

Run (from any folder):
    pip install pandas openpyxl
    python experience_levels.py
"""

from pathlib import Path

import pandas as pd

# ---------------------------------------------------------------------
# 1) Load the data
#    The Excel file sits two folders above this script (project root).
# ---------------------------------------------------------------------
PROJECT_ROOT = Path(__file__).resolve().parents[1]
EXCEL_FILE = PROJECT_ROOT / "data" / "GBS BI HUB - BI Developer - HR Attrition Case Study.xlsx"
SHEET_NAME = "WA_Fn-UseC_-HR-Employee-Attriti"

df = pd.read_excel(EXCEL_FILE, sheet_name=SHEET_NAME)
print(f"Loaded {len(df):,} employees and {df.shape[1]} columns\n")

# ---------------------------------------------------------------------
# 2) Classify  (pd.cut = vectorised "if / elif / else" on ranges)
#    right=False makes each bin [left, right):  [0,5) [5,10) [10,inf)
# ---------------------------------------------------------------------
LEVEL_ORDER = ["Junior", "Mid", "Senior"]

df["ExperienceLevel"] = pd.cut(
    df["TotalWorkingYears"],
    bins=[0, 5, 10, float("inf")],
    labels=LEVEL_ORDER,
    right=False,
)

# Safety check: every employee must get a level
assert df["ExperienceLevel"].notna().all(), "Some employees were not classified"

# ---------------------------------------------------------------------
# 3) Summary table: ExperienceLevel | EmployeeCount
# ---------------------------------------------------------------------
summary = (
    df.groupby("ExperienceLevel", observed=False)
      .size()
      .reindex(LEVEL_ORDER)
      .reset_index(name="EmployeeCount")
)

print(summary.to_string(index=False))
print(f"\nTotal: {summary['EmployeeCount'].sum():,}")

# ---------------------------------------------------------------------
# 4) Bonus insight (useful in the presentation): attrition by level
# ---------------------------------------------------------------------
bonus = (
    df.assign(Left=(df["Attrition"] == "Yes").astype(int))
      .groupby("ExperienceLevel", observed=False)
      .agg(EmployeeCount=("Left", "size"), Leavers=("Left", "sum"))
      .reindex(LEVEL_ORDER)
)
bonus["AttritionRate%"] = (bonus["Leavers"] / bonus["EmployeeCount"] * 100).round(1)
print("\nBonus - attrition by experience level:")
print(bonus.to_string())

# Expected output:
# ExperienceLevel  EmployeeCount
#          Junior            228
#             Mid            493
#          Senior            749
# Total: 1,470
#
# Bonus: Junior 32.9% | Mid 16.6% | Senior 10.7%
