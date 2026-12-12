// =====================================================================
// Query name : DimBusinessTravel   (dimension)
// TravelSort lets visuals show Non-Travel -> Rarely -> Frequently
// (Column tools > Sort by column > TravelSort)
// =====================================================================
let
    Source = HR_Raw,
    KeptColumn = Table.SelectColumns(Source, {"BusinessTravel"}),
    UniqueRows = Table.Distinct(KeptColumn),
    AddedSort = Table.AddColumn(
        UniqueRows,
        "TravelSort",
        each if [BusinessTravel] = "Non-Travel" then 1
             else if [BusinessTravel] = "Travel_Rarely" then 2
             else 3,
        Int64.Type
    ),
    AddedLabel = Table.AddColumn(
        AddedSort,
        "TravelFrequency",
        each Text.Replace([BusinessTravel], "Travel_", ""),   // "Rarely", "Frequently", "Non-Travel"
        type text
    ),
    Sorted = Table.Sort(AddedLabel, {{"TravelSort", Order.Ascending}}),
    AddedKey = Table.AddIndexColumn(Sorted, "BusinessTravelKey", 1, 1, Int64.Type),
    Reordered = Table.ReorderColumns(AddedKey, {"BusinessTravelKey", "BusinessTravel", "TravelFrequency", "TravelSort"})
in
    Reordered
