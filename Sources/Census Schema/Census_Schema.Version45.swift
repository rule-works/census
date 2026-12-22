#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version45 {}
    }

    extension Census_Schema.Version45 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "placements" ADD COLUMN "governs" BOOLEAN"#, as: Void.self),
                #sql(#"ALTER TABLE "placementDepartures" ADD COLUMN "governs" BOOLEAN"#, as: Void.self),
            ]
        }
    }
#endif
