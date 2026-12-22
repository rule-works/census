#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version51 {}
    }

    extension Census_Schema.Version51 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "placements" ADD COLUMN "names" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "placementDepartures" ADD COLUMN "names" TEXT"#, as: Void.self),
            ]
        }
    }
#endif
