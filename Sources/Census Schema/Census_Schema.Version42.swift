#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version42 {}
    }

    extension Census_Schema.Version42 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "placements" ADD COLUMN "id" INTEGER"#, as: Void.self),
                #sql(#"ALTER TABLE "placementDepartures" ADD COLUMN "id" INTEGER"#, as: Void.self),
            ]
        }
    }
#endif
