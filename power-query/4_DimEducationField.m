// =====================================================================
// Query name : DimEducationField   (dimension)
// =====================================================================
let
    Source = HR_Raw,
    KeptColumn = Table.SelectColumns(Source, {"EducationField"}),
    UniqueRows = Table.Distinct(KeptColumn),
    Sorted = Table.Sort(UniqueRows, {{"EducationField", Order.Ascending}}),
    AddedKey = Table.AddIndexColumn(Sorted, "EducationFieldKey", 1, 1, Int64.Type),
    Reordered = Table.ReorderColumns(AddedKey, {"EducationFieldKey", "EducationField"})
in
    Reordered
