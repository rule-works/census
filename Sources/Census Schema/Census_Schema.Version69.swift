#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version69 {}
    }

    extension Census_Schema.Version69 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "placementDepartures" ADD COLUMN "reason" TEXT"#, as: Void.self),
                #sql(#"CREATE TABLE "placementTurns" ("id" INTEGER PRIMARY KEY, "taken" BIGINT NOT NULL)"#, as: Void.self),
                #sql(#"INSERT INTO "placementTurns" ("id", "taken") VALUES (1, 0)"#, as: Void.self),
            ]
        }
    }
#endif
