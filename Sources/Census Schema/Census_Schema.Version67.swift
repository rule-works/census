#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version67 {}
    }

    extension Census_Schema.Version67 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    #"CREATE TABLE "runNamesakes" ("run" INTEGER NOT NULL REFERENCES "runs"("id") ON DELETE CASCADE, "atom" TEXT NOT NULL, "repository" TEXT NOT NULL, "path" TEXT NOT NULL, "kind" TEXT NOT NULL, "sharesShape" BOOLEAN NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "runNamesakesRun" ON "runNamesakes" ("run")"#, as: Void.self),
                #sql(
                    #"INSERT INTO "runUnsettled" ("run") SELECT "id" FROM "runs" WHERE "id" = (SELECT MAX("id") FROM "runs") AND "id" NOT IN (SELECT "run" FROM "runUnsettled")"#,
                    as: Void.self
                ),
            ]
        }
    }
#endif
