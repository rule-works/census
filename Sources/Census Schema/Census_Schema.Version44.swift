#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version44 {}
    }

    extension Census_Schema.Version44 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "placements" ADD COLUMN "baseline" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "placementDepartures" ADD COLUMN "baseline" TEXT"#, as: Void.self),
                #sql(
                    """
                    CREATE TABLE "timedMeasures" (
                        "repository" TEXT NOT NULL,
                        "head" TEXT NOT NULL,
                        "platform" TEXT NOT NULL,
                        "suite" TEXT NOT NULL,
                        "metric" TEXT NOT NULL,
                        "value" BIGINT NOT NULL,
                        "run" TEXT NOT NULL,
                        "at" TIMESTAMP WITH TIME ZONE NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(
                    """
                    CREATE UNIQUE INDEX "timedMeasuresKey" ON "timedMeasures" ("repository", "head", "platform", "metric", "suite")
                    """,
                    as: Void.self
                ),
                #sql(
                    """
                    CREATE TABLE "baselineResults" (
                        "repository" TEXT NOT NULL,
                        "head" TEXT NOT NULL,
                        "kind" TEXT NOT NULL,
                        "state" TEXT NOT NULL,
                        "reason" TEXT NOT NULL,
                        "detail" TEXT NOT NULL,
                        "tests" INTEGER,
                        "testSeconds" INTEGER,
                        "seconds" INTEGER,
                        "run" TEXT NOT NULL,
                        "at" TIMESTAMP WITH TIME ZONE NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(
                    """
                    CREATE UNIQUE INDEX "baselineResultsKey" ON "baselineResults" ("repository", "head", "kind")
                    """,
                    as: Void.self
                ),
            ]
        }
    }
#endif
