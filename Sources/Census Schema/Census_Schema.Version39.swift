#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version39 {}
    }

    extension Census_Schema.Version39 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    """
                    CREATE TABLE "partedTargets" (
                        "revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE,
                        "package" TEXT NOT NULL,
                        "target" TEXT NOT NULL,
                        "parts" TEXT NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "partedTargetsRevision" ON "partedTargets" ("revision")"#, as: Void.self),
                #sql(
                    """
                    CREATE TABLE "bodyDigests" (
                        "revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE,
                        "package" TEXT NOT NULL,
                        "target" TEXT NOT NULL,
                        "declaration" TEXT NOT NULL,
                        "digest" TEXT NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "bodyDigestsRevision" ON "bodyDigests" ("revision")"#, as: Void.self),
                #sql(#"CREATE INDEX "bodyDigestsDigest" ON "bodyDigests" ("digest")"#, as: Void.self),
            ]
        }
    }
#endif
