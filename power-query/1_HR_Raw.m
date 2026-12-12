// =====================================================================
// Query name : HR_Raw   (staging query -> right-click > uncheck "Enable load")
// Purpose    : Read the Excel sheet once, clean it, and feed every
//              dimension and the fact table. It is NOT loaded to the model.
// =====================================================================
let
    // 1) Point to the Excel file (change this path if you move the file)
    FilePath = "C:\Users\Lenovo\OneDrive\Desktop\Claude Project\GBS BI HUB - BI Developer - HR Attrition Case Study (1).xlsx",
    Source = Excel.Workbook(File.Contents(FilePath), null, true),

    // 2) Pick the data sheet (not the "Task Info" sheet)
    RawSheet = Source{[Item = "WA_Fn-UseC_-HR-Employee-Attriti", Kind = "Sheet"]}[Data],

    // 3) First row contains column names
    PromotedHeaders = Table.PromoteHeaders(RawSheet, [PromoteAllScalars = true]),

    // 4) Drop columns that add no information:
    //    EmployeeCount = always 1, Over18 = always "Y", StandardHours = always 80
    //    DailyRate / HourlyRate / MonthlyRate = undocumented & inconsistent with MonthlyIncome
    RemovedUseless = Table.RemoveColumns(
        PromotedHeaders,
        {"EmployeeCount", "Over18", "StandardHours", "DailyRate", "HourlyRate", "MonthlyRate"}
    ),

    // 5) Set correct data types (never leave "Any" type)
    ChangedTypes = Table.TransformColumnTypes(
        RemovedUseless,
        {
            {"EmployeeNumber", Int64.Type},
            {"Age", Int64.Type},
            {"Attrition", type text},
            {"BusinessTravel", type text},
            {"Department", type text},
            {"DistanceFromHome", Int64.Type},
            {"Education", Int64.Type},
            {"EducationField", type text},
            {"EnvironmentSatisfaction", Int64.Type},
            {"Gender", type text},
            {"JobInvolvement", Int64.Type},
            {"JobLevel", Int64.Type},
            {"JobRole", type text},
            {"JobSatisfaction", Int64.Type},
            {"MaritalStatus", type text},
            {"MonthlyIncome", Int64.Type},
            {"NumCompaniesWorked", Int64.Type},
            {"OverTime", type text},
            {"PercentSalaryHike", Int64.Type},
            {"PerformanceRating", Int64.Type},
            {"RelationshipSatisfaction", Int64.Type},
            {"StockOptionLevel", Int64.Type},
            {"TotalWorkingYears", Int64.Type},
            {"TrainingTimesLastYear", Int64.Type},
            {"WorkLifeBalance", Int64.Type},
            {"YearsAtCompany", Int64.Type},
            {"YearsInCurrentRole", Int64.Type},
            {"YearsSinceLastPromotion", Int64.Type},
            {"YearsWithCurrManager", Int64.Type}
        }
    ),

    // 6) Trim stray spaces in text columns (defensive cleaning)
    Trimmed = Table.TransformColumns(
        ChangedTypes,
        {
            {"Attrition", Text.Trim, type text},
            {"BusinessTravel", Text.Trim, type text},
            {"Department", Text.Trim, type text},
            {"EducationField", Text.Trim, type text},
            {"Gender", Text.Trim, type text},
            {"JobRole", Text.Trim, type text},
            {"MaritalStatus", Text.Trim, type text},
            {"OverTime", Text.Trim, type text}
        }
    )
in
    Trimmed
