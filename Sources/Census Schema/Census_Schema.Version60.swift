#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version60 {}
    }

    extension Census_Schema.Version60 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    """
                    CREATE TABLE "interfaceTags" (
                        "repository" TEXT NOT NULL,
                        "tag" TEXT NOT NULL,
                        "head" TEXT NOT NULL,
                        "platform" TEXT NOT NULL,
                        "run" TEXT NOT NULL,
                        "at" TIMESTAMP WITH TIME ZONE NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "interfaceTagsKey" ON "interfaceTags" ("repository")"#, as: Void.self),
                #sql(
                    """
                    CREATE TABLE "interfaceTagEntries" (
                        "repository" TEXT NOT NULL,
                        "ordinal" INTEGER NOT NULL,
                        "module" TEXT NOT NULL,
                        "kind" TEXT NOT NULL,
                        "name" TEXT NOT NULL,
                        "declaration" TEXT NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "interfaceTagEntriesKey" ON "interfaceTagEntries" ("repository", "ordinal")"#, as: Void.self),
            ]
        }
    }
#endif
