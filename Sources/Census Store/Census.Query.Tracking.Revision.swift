#if Store
    import Census
    import Census_SQL
    import Census_Rules

    extension Census.Query.Tracking {
        struct Revision: Sendable {
            let repository: Census.Repository.ID
            let head: Swift.String
            let declarations: [Census.Declaration.Record]
            let failed: Swift.Set<Swift.String>
        }
    }
#endif
