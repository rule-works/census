#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version47 {}
    }

    extension Census_Schema.Version47 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "verdicts" ADD COLUMN "destination" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "verdicts" ADD COLUMN "issue" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "verdicts" ADD COLUMN "who" TEXT"#, as: Void.self),
                #sql(
                    """
                    CREATE TABLE "runHeights" (
                        "run" INTEGER NOT NULL REFERENCES "runs"("id") ON DELETE CASCADE,
                        "package" TEXT NOT NULL,
                        "height" INTEGER NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "runHeightsKey" ON "runHeights" ("run", "package")"#, as: Void.self),
                #sql(
                    """
                    CREATE TABLE "runLevels" (
                        "run" INTEGER NOT NULL REFERENCES "runs"("id") ON DELETE CASCADE,
                        "repository" TEXT NOT NULL,
                        "rule" TEXT NOT NULL,
                        "findings" INTEGER NOT NULL,
                        "exceptions" INTEGER NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "runLevelsKey" ON "runLevels" ("repository", "run", "rule")"#, as: Void.self),
                #sql(
                    """
                    CREATE TABLE "ruleZeros" (
                        "repository" TEXT NOT NULL,
                        "rule" TEXT NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "ruleZerosKey" ON "ruleZeros" ("repository", "rule")"#, as: Void.self),
                #sql(
                    """
                    INSERT INTO "runUnsettled" ("run")
                    SELECT "id" FROM "runs"
                    WHERE "id" = (SELECT MAX("id") FROM "runs") AND "id" NOT IN (SELECT "run" FROM "runUnsettled")
                    """,
                    as: Void.self
                ),
            ]
        }
    }
#endif
