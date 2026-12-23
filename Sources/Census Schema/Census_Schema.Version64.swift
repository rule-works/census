#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version64 {}
    }

    extension Census_Schema.Version64 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    #"CREATE TABLE "placementClasses" ("owner" TEXT NOT NULL, "name" TEXT NOT NULL, "class" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "placementClasses" ("owner", "name", "class", "at") SELECT "owner", "name", "class", "at" FROM "placements" WHERE "class" IN ('atom', 'composition')"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "placementClasses" ("owner", "name", "class", "at") SELECT "owner", "name", "class", "at" FROM "placementDepartures" WHERE "class" IN ('atom', 'composition')"#,
                    as: Void.self
                ),
                #sql(#"UPDATE "placements" SET "class" = NULL WHERE "class" IN ('atom', 'composition')"#, as: Void.self),
                #sql(#"UPDATE "placementDepartures" SET "class" = NULL WHERE "class" IN ('atom', 'composition')"#, as: Void.self),
                #sql(
                    #"INSERT INTO "runUnsettled" ("run") SELECT "id" FROM "runs" WHERE "id" = (SELECT MAX("id") FROM "runs") AND "id" NOT IN (SELECT "run" FROM "runUnsettled")"#,
                    as: Void.self
                ),
            ]
        }
    }
#endif
