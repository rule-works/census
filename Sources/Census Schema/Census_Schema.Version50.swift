#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version50 {}
    }

    extension Census_Schema.Version50 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    """
                    CREATE TABLE "bodyPassages" (
                        "revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE,
                        "package" TEXT NOT NULL,
                        "target" TEXT NOT NULL,
                        "declaration" TEXT NOT NULL,
                        "kind" TEXT NOT NULL,
                        "digest" TEXT NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "bodyPassagesRevision" ON "bodyPassages" ("revision")"#, as: Void.self),
                #sql(#"CREATE INDEX "bodyPassagesDigest" ON "bodyPassages" ("digest")"#, as: Void.self),
            ]
        }
    }
#endif
