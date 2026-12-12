# HR Attrition Analysis

A Power BI case study on employee attrition: who leaves, why they leave, and what HR could do about it. The work covers a star-schema model built in Power Query, a DAX layer, a SQL layer that rebuilds the same model in a database, and a short Python script.

## The business question

The company in the dataset loses about one employee in six. HR wants three things answered:

1. Which groups leave more than the company average, and by how much?
2. What is driving it, and how strong is each driver?
3. Who is still here but likely to leave next, so retention effort can be aimed before the resignation, not after it.

The dashboard answers all three on four pages, and the report ends with seven recommended actions, each tied to a target.

## Dataset

- 1,470 employees, 35 columns, one row per employee.
- File: `data/GBS BI HUB - BI Developer - HR Attrition Case Study.xlsx`, sheet `WA_Fn-UseC_-HR-Employee-Attriti`. A second sheet holds the task brief.
- Fields cover demographics (age, gender, marital status, distance from home), job (department, role, level, years in role, years with current manager), pay (monthly income, salary hike, stock options), satisfaction scores, overtime and business travel.
- It is a single snapshot with no dates, so trends in the report are read along career stage (tenure, age, pay band) rather than over calendar time.
- Source: the IBM HR Analytics Employee Attrition dataset, a public sample dataset.

## Star schema

One fact table and five dimensions. Text attributes are replaced by integer keys in the fact table, so every slice on the report goes through a dimension. The model is built entirely in Power Query (M); the queries are in `power-query/`.

```mermaid
erDiagram
    DimDepartment ||--o{ FactEmployee : DepartmentKey
    DimJobRole ||--o{ FactEmployee : JobRoleKey
    DimEducationField ||--o{ FactEmployee : EducationFieldKey
    DimBusinessTravel ||--o{ FactEmployee : BusinessTravelKey
    FactEmployee ||--|| DimEmployee : EmployeeNumber
```

| Table | Type | Rows | Key | What it holds |
| --- | --- | --- | --- | --- |
| `FactEmployee` | Fact | 1,470 | EmployeeNumber | Four dimension keys, `AttritionFlag`, `OverTimeFlag`, income, tenure, satisfaction and age, plus the calculated risk columns |
| `DimDepartment` | Dimension | 3 | DepartmentKey | Human Resources, Research & Development, Sales |
| `DimJobRole` | Dimension | 9 | JobRoleKey | Job role plus a `RoleType` of Manager or Individual Contributor |
| `DimEmployee` | Dimension | 1,470 | EmployeeNumber | Descriptive attributes and the bands used for slicing: age band, tenure band, income band, education level, satisfaction labels |
| `DimEducationField` | Dimension | 6 | EducationFieldKey | Education field |
| `DimBusinessTravel` | Dimension | 3 | BusinessTravelKey | Travel frequency plus a sort column so it orders Non-Travel, Rarely, Frequently |

`DimEmployee` is one row per employee and relates to the fact table on `EmployeeNumber` with cross-filtering in both directions. Every `*Sort` column exists so bands and labels appear in logical order in visuals instead of alphabetical order.

## DAX layer

`dax/Measures.dax` holds 27 measures in a dedicated `_Measures` table. All of them are written with `VAR` / `RETURN`, and each one carries its expected value in a comment, so a reviewer can check the model without a database.

`dax/CalculatedColumns.dax` holds four calculated columns on `FactEmployee`: `Risk Score` (0 to 7, one point per known attrition driver), `Risk Band` (High 4+, Medium 2-3, Low 0-1), `Risk Band Sort` (sort helper for the band label) and `Is Income Outlier` (IQR rule).

Three of the measures, as written in the file:

```dax
Attrition Rate % =
VAR Leavers = [Attrition Count]
VAR TotalHeadcount = [Total Employees]
RETURN
    DIVIDE ( Leavers, TotalHeadcount )
// Expected: 16.1%
```

```dax
Overtime Risk Multiplier =
// "Employees who work overtime leave X times more often"
VAR WithOT = [Overtime Attrition Rate %]
VAR WithoutOT = [No Overtime Attrition Rate %]
RETURN
    DIVIDE ( WithOT, WithoutOT )
// Expected: 2.9x
```

```dax
High Risk Active Employees =
// Current employees with 4+ risk factors -> retention watch-list
VAR RiskThreshold = 4
VAR AtRisk =
    FILTER (
        FactEmployee,
        FactEmployee[AttritionFlag] = 0
            && FactEmployee[Risk Score] >= RiskThreshold
    )
RETURN
    COALESCE ( COUNTROWS ( AtRisk ), 0 )
// Expected: 124
```

The rest of the file is grouped the same way: headcount, rates and a filter-independent company benchmark, the overtime driver, income comparisons, early attrition, cost of attrition, risk, IQR outliers, and a few ranking and dynamic-title measures.

## SQL layer

`sql/` rebuilds the same star schema in a database and answers the reporting question in SQL.

| File | What it does |
| --- | --- |
| `01_create_and_load_tables.sql` | Drops and recreates `DimDepartment`, `DimJobRole` and `FactEmployee`, then inserts all rows. Safe to run again. Works on SQL Server 2016+, PostgreSQL, MySQL 8+ and SQLite. |
| `02_attrition_by_department_jobrole.sql` | The required query: attrition count, headcount and average monthly income per department and job role, sorted by attrition count descending. Expected result is in a comment at the bottom of the file. |
| `run_sql.py` | Runs both scripts against an in-memory SQLite database and prints the result. No server or setup needed. |
| `star-schema-csv/` | The three tables exported as CSV, for loading into another tool. |

Run it with Python 3 and nothing else:

```bash
python sql/run_sql.py
```

The output starts with the row counts and then the query result:

```
DimDepartment      3 rows
DimJobRole         9 rows
FactEmployee    1470 rows

Department              JobRole                    AttritionCount  Headcount  AvgMonthlyIncome
----------------------  -------------------------  --------------  ---------  ----------------
Research & Development  Laboratory Technician      62              259        3237.17
Sales                   Sales Executive            57              326        6924.28
...
```

Laboratory Technician loses the most people in absolute terms (62), while Sales Representative has the highest rate of the role groups (39.8%).

## Report pages

The report has four pages. Screenshots of each are in `images/`.

### 1. Overview

![Overview page](images/01-overview.png)

Six KPI cards, attrition rate by job role with conditional colouring against the company average, leavers and rate by department, and a donut of left versus stayed. Four slicers (department, gender, age band, job role) filter the whole page.

### 2. Attrition Drivers

![Attrition Drivers page](images/02-attrition-drivers.png)

Each driver is compared against the 16.1% company line: overtime, job level, stock options, marital status, environment satisfaction, work-life balance and travel frequency, plus a job role by overtime heatmap and two cards for the overtime multiplier and the income gap.

### 3. Trends & Outliers

![Trends & Outliers page](images/03-trends-and-outliers.png)

Attrition by tenure, age band and income band, an income versus total working years scatter plot that flags the 114 IQR outliers, and a table showing the outliers are senior staff (job levels 4 and 5), not data errors.

### 4. Risk & Actions

![Risk & Actions page](images/04-risk-and-actions.png)

Actual attrition by risk score, the retention watch-list of the 124 active employees scoring 4 or more, and the seven recommended actions with their evidence.

## Key findings

- **16.1% attrition.** 237 of 1,470 employees left; 1,233 are still active.
- **Overtime is the strongest single driver.** Employees who work overtime leave at 30.5% against 10.4% for those who do not, so overtime workers are 2.9 times more likely to leave.
- **Attrition is front-loaded.** 43% of leavers (102 of 237) left within their first two years, and the first-year rate is 34.9%.
- **Job role spreads attrition more widely than department.** Sales Representatives leave at 39.8% and Laboratory Technicians at 23.9% against a 16.1% company average, while department rates sit between 13.8% and 20.6%.
- **Pay and tenure separate leavers from stayers.** Leavers earned 29.9% less per month (4,787 against 6,833) and had shorter tenure (5.1 years against 7.4).
- **The risk score works.** 124 current employees score 4 or more of 7 risk factors. In the historical data, 48.8% of employees in that group left, against 16.1% company-wide; employees scoring 0 left at 4.0%.
- **The outliers are real people, not bad data.** 114 employees sit above the IQR upper fence of 16,581 in monthly income. All are job level 4 or 5, and they are flagged in the report rather than removed.
- **Cost of attrition.** At an assumed replacement cost of 50% of annual salary, the 237 leavers represent about 6.81M a year.

## How to open the Power BI project

1. Install Power BI Desktop (a current version; the project format used here is supported in recent releases).
2. Clone or download this repository, then open `powerbi/HR_Attrition.pbip` with File > Open in Power BI Desktop. Open the `.pbip` file, not the report folder.
3. The model ships with its data cache, so the four pages render with data straight away. No refresh is needed to read the report.
4. To reload from the Excel file: Home > Transform data > Edit parameters > `DataFilePath`, point it at `data/GBS BI HUB - BI Developer - HR Attrition Case Study.xlsx` on your machine, then Refresh. The parameter currently holds the original author's local path, which will not exist on your computer, so this step is only needed if you want to refresh rather than just read.
5. The project is stored as text: the model as TMDL under `powerbi/HR_Attrition.SemanticModel/` and the report as PBIR under `powerbi/HR_Attrition.Report/`. Every table, measure, relationship and visual can be read and diffed without opening Power BI.

## Repository structure

```
hr-attrition-case-study/
├── README.md
├── .gitignore
├── data/
│   └── GBS BI HUB - BI Developer - HR Attrition Case Study.xlsx
├── sql/
│   ├── 01_create_and_load_tables.sql
│   ├── 02_attrition_by_department_jobrole.sql
│   ├── run_sql.py
│   └── star-schema-csv/
│       ├── DimDepartment.csv
│       ├── DimJobRole.csv
│       └── FactEmployee.csv
├── dax/
│   ├── Measures.dax
│   └── CalculatedColumns.dax
├── power-query/
│   ├── 1_HR_Raw.m
│   ├── 2_DimDepartment.m
│   ├── 3_DimJobRole.m
│   ├── 4_DimEducationField.m
│   ├── 5_DimBusinessTravel.m
│   ├── 6_DimEmployee.m
│   └── 7_FactEmployee.m
├── powerbi/
│   ├── HR_Attrition.pbip
│   ├── HR_Attrition.Report/        (PBIR: report pages and visuals as JSON)
│   └── HR_Attrition.SemanticModel/ (TMDL: tables, measures, relationships)
├── python/
│   └── experience_levels.py
├── presentation/
│   └── HR_Attrition_Presentation.pptx
└── images/
    ├── 01-overview.png
    ├── 02-attrition-drivers.png
    ├── 03-trends-and-outliers.png
    └── 04-risk-and-actions.png
```

## Running the Python script

`python/experience_levels.py` classifies employees into experience levels by total working years (Junior under 5, Mid 5 to 9, Senior 10 or more) and prints a summary table.

```bash
pip install pandas openpyxl
python python/experience_levels.py
```

Expected output: Junior 228, Mid 493, Senior 749. Attrition by level is 32.9% for Junior, 16.6% for Mid and 10.7% for Senior.

## Notes and limitations

- The dataset is a single snapshot without dates, so "trends" are differences between career stages, not a time series.
- The cost of attrition (6.81M) rests on one stated assumption: replacing an employee costs about 50% of their annual salary. It is a planning figure, not an accounting one.
- The findings are correlations in one company's data. The risk score is a prioritisation tool for retention conversations, not a prediction to act on without a manager's judgement.
- Salary outliers were kept in the model and flagged with the IQR rule, because they are senior roles rather than data errors.
