// =====================================================================
// Query name : DimDepartment   (dimension - one row per department)
// =====================================================================
let
    Source = HR_Raw,
    KeptColumn = Table.SelectColumns(Source, {"Department"}),
    UniqueRows = Table.Distinct(KeptColumn),
    Sorted = Table.Sort(UniqueRows, {{"Department", Order.Ascending}}),
    // Surrogate key: a simple whole number that the fact table will point to
    AddedKey = Table.AddIndexColumn(Sorted, "DepartmentKey", 1, 1, Int64.Type),
    Reordered = Table.ReorderColumns(AddedKey, {"DepartmentKey", "Department"})
in
    Reordered
