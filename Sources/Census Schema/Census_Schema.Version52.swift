#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version52 {}
    }

    extension Census_Schema.Version52 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    """
                    CREATE TABLE "mentions" (
                        "revision" INTEGER NOT NULL,
                        "package" TEXT NOT NULL,
                        "target" TEXT NOT NULL,
                        "file" TEXT NOT NULL,
                        "name" TEXT NOT NULL,
                        "lines" TEXT NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(
                    """
                    CREATE INDEX "mentionsName" ON "mentions" ("name", "revision")
                    """,
                    as: Void.self
                ),
                #sql(
                    """
                    CREATE INDEX "mentionsRevision" ON "mentions" ("revision")
                    """,
                    as: Void.self
                ),
            ]
        }
    }
#endif
