#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version40 {}
    }

    extension Census_Schema.Version40 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    """
                    CREATE TABLE "lintSites" (
                        "repository" TEXT NOT NULL,
                        "head" TEXT NOT NULL,
                        "tool" TEXT NOT NULL,
                        "rule" TEXT NOT NULL,
                        "severity" TEXT NOT NULL,
                        "file" TEXT NOT NULL,
                        "line" INTEGER NOT NULL,
                        "column" INTEGER NOT NULL,
                        "message" TEXT NOT NULL,
                        "run" TEXT NOT NULL,
                        "at" TIMESTAMP WITH TIME ZONE NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(
                    """
                    CREATE INDEX "lintSitesRule" ON "lintSites" ("repository", "tool", "rule")
                    """,
                    as: Void.self
                ),
            ]
        }
    }
#endif
