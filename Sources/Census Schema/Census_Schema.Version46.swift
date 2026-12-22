#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version46 {}
    }

    extension Census_Schema.Version46 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "placements" ADD COLUMN "vendor" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "placements" ADD COLUMN "clash" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "placementDepartures" ADD COLUMN "vendor" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "placementDepartures" ADD COLUMN "clash" TEXT"#, as: Void.self),
            ]
        }
    }
#endif
