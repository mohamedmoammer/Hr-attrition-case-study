/* =====================================================================
   STEP 2 - Task 7: attrition count and average monthly income per
            Department and Job Role, sorted by attrition count (desc).

   Run 01_create_and_load_tables.sql first (it creates and fills the tables).
   Star schema:  FactEmployee.DepartmentKey -> DimDepartment.DepartmentKey
                 FactEmployee.JobRoleKey    -> DimJobRole.JobRoleKey
   ===================================================================== */

SELECT
    d.Department,
    j.JobRole,
    SUM(f.AttritionFlag)                                   AS AttritionCount,
    COUNT(*)                                               AS Headcount,
    ROUND(AVG(CAST(f.MonthlyIncome AS DECIMAL(10, 2))), 2) AS AvgMonthlyIncome
FROM FactEmployee AS f
INNER JOIN DimDepartment AS d
        ON f.DepartmentKey = d.DepartmentKey
INNER JOIN DimJobRole AS j
        ON f.JobRoleKey = j.JobRoleKey
GROUP BY
    d.Department,
    j.JobRole
ORDER BY
    AttritionCount DESC,
    d.Department,          -- tie-breakers make the order deterministic
    j.JobRole;


-- Note: AttritionFlag is 1 (left) / 0 (stayed), so SUM() = number of leavers.
-- If attrition were stored as text, the equivalent would be
-- SUM(CASE WHEN Attrition = 'Yes' THEN 1 ELSE 0 END).


/* ---------- Expected result -----------------------------------------
Department              JobRole                    Attrition  Headcount  AvgIncome
Research & Development  Laboratory Technician          62        259      3,237.17
Sales                   Sales Executive                57        326      6,924.28
Research & Development  Research Scientist             47        292      3,239.97
Sales                   Sales Representative           33         83      2,626.00
Human Resources         Human Resources                12         52      4,235.75
Research & Development  Manufacturing Director         10        145      7,295.14
Research & Development  Healthcare Representative       9        131      7,528.76
Research & Development  Manager                         3         54     17,130.33
Research & Development  Research Director               2         80     16,033.55
Sales                   Manager                         2         37     16,986.97
Human Resources         Manager                         0         11     18,088.64
(11 rows - "Manager" appears in 3 departments)
--------------------------------------------------------------------- */
