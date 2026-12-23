#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version55 {}
    }

    extension Census_Schema.Version55 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    """
                    CREATE TABLE "targetLines" (
                        "repository" TEXT NOT NULL,
                        "head" TEXT NOT NULL,
                        "target" TEXT NOT NULL,
                        "lines" INTEGER NOT NULL,
                        "at" TIMESTAMP WITH TIME ZONE NOT NULL,
                        PRIMARY KEY ("repository", "head", "target")
                    )
                    """,
                    as: Void.self
                ),
                #sql(
                    """
                    CREATE INDEX "targetLinesAt" ON "targetLines" ("repository", "at")
                    """,
                    as: Void.self
                ),
            ]
        }
    }
#endif
