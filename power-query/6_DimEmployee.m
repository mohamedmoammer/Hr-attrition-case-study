// =====================================================================
// Query name : DimEmployee   (dimension - one row per employee)
// Holds descriptive attributes + "bands" (groups) used for slicing.
// Every *Sort column is used with "Sort by column" so bands appear in
// logical order (e.g. 18-24 before 25-34), not alphabetical order.
// =====================================================================
let
    Source = HR_Raw,
    KeptColumns = Table.SelectColumns(
        Source,
        {
            "EmployeeNumber", "Attrition", "OverTime", "Gender", "MaritalStatus", "Age",
            "Education", "TotalWorkingYears", "YearsAtCompany", "MonthlyIncome",
            "DistanceFromHome", "JobLevel", "StockOptionLevel",
            "JobSatisfaction", "EnvironmentSatisfaction", "WorkLifeBalance",
            "JobInvolvement", "RelationshipSatisfaction", "PerformanceRating"
        }
    ),

    // ---- Status labels ------------------------------------------------
    AddStatus = Table.AddColumn(KeptColumns, "AttritionStatus",
        each if [Attrition] = "Yes" then "Left" else "Stayed", type text),

    // ---- Education level names (1..5 per dataset dictionary) ----------
    AddEduLevel = Table.AddColumn(AddStatus, "EducationLevel",
        each {"Below College", "College", "Bachelor", "Master", "Doctor"}{[Education] - 1}, type text),

    // ---- Age band ------------------------------------------------------
    AddAgeBand = Table.AddColumn(AddEduLevel, "AgeBand",
        each if [Age] < 25 then "18-24"
             else if [Age] < 35 then "25-34"
             else if [Age] < 45 then "35-44"
             else if [Age] < 55 then "45-54"
             else "55+", type text),
    AddAgeSort = Table.AddColumn(AddAgeBand, "AgeBandSort",
        each if [Age] < 25 then 1 else if [Age] < 35 then 2 else if [Age] < 45 then 3 else if [Age] < 55 then 4 else 5,
        Int64.Type),

    // ---- Experience level (same rule as the Python task) --------------
    AddExperience = Table.AddColumn(AddAgeSort, "ExperienceLevel",
        each if [TotalWorkingYears] < 5 then "Junior (<5)"
             else if [TotalWorkingYears] < 10 then "Mid (5-9)"
             else "Senior (10+)", type text),
    AddExperienceSort = Table.AddColumn(AddExperience, "ExperienceSort",
        each if [TotalWorkingYears] < 5 then 1 else if [TotalWorkingYears] < 10 then 2 else 3, Int64.Type),

    // ---- Tenure band (years at this company) ---------------------------
    AddTenure = Table.AddColumn(AddExperienceSort, "TenureBand",
        each if [YearsAtCompany] <= 1 then "0-1 yrs"
             else if [YearsAtCompany] <= 3 then "2-3 yrs"
             else if [YearsAtCompany] <= 5 then "4-5 yrs"
             else if [YearsAtCompany] <= 10 then "6-10 yrs"
             else "10+ yrs", type text),
    AddTenureSort = Table.AddColumn(AddTenure, "TenureSort",
        each if [YearsAtCompany] <= 1 then 1 else if [YearsAtCompany] <= 3 then 2
             else if [YearsAtCompany] <= 5 then 3 else if [YearsAtCompany] <= 10 then 4 else 5, Int64.Type),

    // ---- Income band ---------------------------------------------------
    AddIncome = Table.AddColumn(AddTenureSort, "IncomeBand",
        each if [MonthlyIncome] < 3000 then "<3K"
             else if [MonthlyIncome] < 5000 then "3K-5K"
             else if [MonthlyIncome] < 8000 then "5K-8K"
             else if [MonthlyIncome] < 12000 then "8K-12K"
             else "12K+", type text),
    AddIncomeSort = Table.AddColumn(AddIncome, "IncomeSort",
        each if [MonthlyIncome] < 3000 then 1 else if [MonthlyIncome] < 5000 then 2
             else if [MonthlyIncome] < 8000 then 3 else if [MonthlyIncome] < 12000 then 4 else 5, Int64.Type),

    // ---- Distance band -------------------------------------------------
    AddDistance = Table.AddColumn(AddIncomeSort, "DistanceBand",
        each if [DistanceFromHome] <= 5 then "1-5 km"
             else if [DistanceFromHome] <= 10 then "6-10 km"
             else if [DistanceFromHome] <= 20 then "11-20 km"
             else "21+ km", type text),
    AddDistanceSort = Table.AddColumn(AddDistance, "DistanceSort",
        each if [DistanceFromHome] <= 5 then 1 else if [DistanceFromHome] <= 10 then 2
             else if [DistanceFromHome] <= 20 then 3 else 4, Int64.Type),

    // ---- Survey scores 1..4 turned into readable labels ----------------
    Rating4 = {"1 - Low", "2 - Medium", "3 - High", "4 - Very High"},
    AddJobSat = Table.AddColumn(AddDistanceSort, "JobSatisfactionLabel",
        each Rating4{[JobSatisfaction] - 1}, type text),
    AddEnvSat = Table.AddColumn(AddJobSat, "EnvironmentSatisfactionLabel",
        each Rating4{[EnvironmentSatisfaction] - 1}, type text),
    AddInvolve = Table.AddColumn(AddEnvSat, "JobInvolvementLabel",
        each Rating4{[JobInvolvement] - 1}, type text),
    AddRelSat = Table.AddColumn(AddInvolve, "RelationshipSatisfactionLabel",
        each Rating4{[RelationshipSatisfaction] - 1}, type text),
    AddWLB = Table.AddColumn(AddRelSat, "WorkLifeBalanceLabel",
        each {"1 - Bad", "2 - Good", "3 - Better", "4 - Best"}{[WorkLifeBalance] - 1}, type text),
    AddJobLevel = Table.AddColumn(AddWLB, "JobLevelLabel",
        each "Level " & Text.From([JobLevel]), type text),
    AddStock = Table.AddColumn(AddJobLevel, "StockOptionLabel",
        each "Stock " & Text.From([StockOptionLevel]), type text),
    AddPerf = Table.AddColumn(AddStock, "PerformanceLabel",
        each if [PerformanceRating] = 4 then "4 - Outstanding" else "3 - Excellent", type text),

    // ---- Keep only descriptive columns (numbers live in the fact) -----
    Final = Table.SelectColumns(
        AddPerf,
        {
            "EmployeeNumber", "AttritionStatus", "OverTime", "Gender", "MaritalStatus",
            "EducationLevel", "AgeBand", "AgeBandSort", "ExperienceLevel", "ExperienceSort",
            "TenureBand", "TenureSort", "IncomeBand", "IncomeSort", "DistanceBand", "DistanceSort",
            "JobLevelLabel", "StockOptionLabel", "PerformanceLabel",
            "JobSatisfactionLabel", "EnvironmentSatisfactionLabel", "JobInvolvementLabel",
            "RelationshipSatisfactionLabel", "WorkLifeBalanceLabel"
        }
    )
in
    Final
