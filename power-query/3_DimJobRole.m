// =====================================================================
// Query name : DimJobRole   (dimension - one row per job role)
// Note: "Manager" exists in 3 departments; the role dimension stays
//       independent of department, the fact row carries both keys.
// =====================================================================
let
    Source = HR_Raw,
    KeptColumns = Table.SelectColumns(Source, {"JobRole"}),
    UniqueRows = Table.Distinct(KeptColumns),
    Sorted = Table.Sort(UniqueRows, {{"JobRole", Order.Ascending}}),
    AddedKey = Table.AddIndexColumn(Sorted, "JobRoleKey", 1, 1, Int64.Type),
    // Extra attribute: is this a managerial / leadership role?
    AddedRoleType = Table.AddColumn(
        AddedKey,
        "RoleType",
        each if List.Contains({"Manager", "Research Director", "Manufacturing Director"}, [JobRole])
             then "Leadership"
             else "Individual Contributor",
        type text
    ),
    Reordered = Table.ReorderColumns(AddedRoleType, {"JobRoleKey", "JobRole", "RoleType"})
in
    Reordered
