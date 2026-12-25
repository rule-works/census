#if Store
    import Census
    import Census_Rules

    extension Census.Query.Following {
        // UNFROZEN: One renamed repository of the inventory and the names it had.
        struct Renamed: Sendable {
            let current: Swift.String
            let spelled: Swift.String
            let former: [Swift.String]
        }
    }
#endif
