// =====================================================================
// Query name : FactEmployee   (fact table - one row per employee)
// Contains: foreign keys to every dimension + numeric values to aggregate.
// Text columns are replaced by keys (that is what makes it a star schema).
// =====================================================================
let
    Source = HR_Raw,

    // ---- Look up the surrogate key of each dimension (Merge Queries) ---
    MergeDept = Table.NestedJoin(Source, {"Department"}, DimDepartment, {"Department"}, "Dept", JoinKind.LeftOuter),
    ExpandDept = Table.ExpandTableColumn(MergeDept, "Dept", {"DepartmentKey"}),

    MergeRole = Table.NestedJoin(ExpandDept, {"JobRole"}, DimJobRole, {"JobRole"}, "Role", JoinKind.LeftOuter),
    ExpandRole = Table.ExpandTableColumn(MergeRole, "Role", {"JobRoleKey"}),

    MergeEdu = Table.NestedJoin(ExpandRole, {"EducationField"}, DimEducationField, {"EducationField"}, "Edu", JoinKind.LeftOuter),
    ExpandEdu = Table.ExpandTableColumn(MergeEdu, "Edu", {"EducationFieldKey"}),

    MergeTravel = Table.NestedJoin(ExpandEdu, {"BusinessTravel"}, DimBusinessTravel, {"BusinessTravel"}, "Trv", JoinKind.LeftOuter),
    ExpandTravel = Table.ExpandTableColumn(MergeTravel, "Trv", {"BusinessTravelKey"}),

    // ---- Yes/No turned into 1/0 so they can be summed -----------------
    AddAttritionFlag = Table.AddColumn(ExpandTravel, "AttritionFlag",
        each if [Attrition] = "Yes" then 1 else 0, Int64.Type),
    AddOverTimeFlag = Table.AddColumn(AddAttritionFlag, "OverTimeFlag",
        each if [OverTime] = "Yes" then 1 else 0, Int64.Type),

    // ---- Keep keys + numbers only --------------------------------------
    Final = Table.SelectColumns(
        AddOverTimeFlag,
        {
            "EmployeeNumber", "DepartmentKey", "JobRoleKey", "EducationFieldKey", "BusinessTravelKey",
            "AttritionFlag", "OverTimeFlag",
            "Age", "MonthlyIncome", "PercentSalaryHike", "JobLevel", "StockOptionLevel", "PerformanceRating",
            "JobSatisfaction", "EnvironmentSatisfaction", "RelationshipSatisfaction", "WorkLifeBalance", "JobInvolvement",
            "TrainingTimesLastYear", "DistanceFromHome", "NumCompaniesWorked",
            "TotalWorkingYears", "YearsAtCompany", "YearsInCurrentRole", "YearsSinceLastPromotion", "YearsWithCurrManager"
        }
    ),
    TypedKeys = Table.TransformColumnTypes(
        Final,
        {
            {"DepartmentKey", Int64.Type}, {"JobRoleKey", Int64.Type},
            {"EducationFieldKey", Int64.Type}, {"BusinessTravelKey", Int64.Type}
        }
    )
in
    TypedKeys
