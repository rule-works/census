#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version53 {}
    }

    extension Census_Schema.Version53 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    """
                    CREATE TABLE "testCounts" (
                        "repository" TEXT NOT NULL,
                        "head" TEXT NOT NULL,
                        "rule" TEXT NOT NULL,
                        "findings" INTEGER NOT NULL,
                        "platform" TEXT NOT NULL,
                        "run" TEXT NOT NULL,
                        "at" TIMESTAMP WITH TIME ZONE NOT NULL,
                        PRIMARY KEY ("repository", "head", "rule")
                    )
                    """,
                    as: Void.self
                ),
                #sql(
                    """
                    CREATE INDEX "testCountsAt" ON "testCounts" ("repository", "at")
                    """,
                    as: Void.self
                ),
                #sql(
                    """
                    CREATE TABLE "testBodies" (
                        "repository" TEXT NOT NULL,
                        "file" TEXT NOT NULL,
                        "line" INTEGER NOT NULL,
                        "name" TEXT NOT NULL,
                        "digest" TEXT NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(
                    """
                    CREATE INDEX "testBodiesRepository" ON "testBodies" ("repository")
                    """,
                    as: Void.self
                ),
                #sql(
                    """
                    CREATE INDEX "testBodiesDigest" ON "testBodies" ("digest", "repository")
                    """,
                    as: Void.self
                ),
            ]
        }
    }
#endif
