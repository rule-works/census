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
                    CREATE TABLE "allocationGrowth" (
                        "repository" TEXT NOT NULL,
                        "head" TEXT NOT NULL,
                        "target" TEXT NOT NULL,
                        "call" TEXT NOT NULL,
                        "reason" TEXT NOT NULL,
                        "size" BIGINT NOT NULL,
                        "calls" BIGINT NOT NULL,
                        "bytes" BIGINT NOT NULL,
                        "doubledCalls" BIGINT NOT NULL,
                        "twiceBytes" BIGINT NOT NULL,
                        "run" TEXT NOT NULL,
                        "at" TIMESTAMP WITH TIME ZONE NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "allocationGrowthRepository" ON "allocationGrowth" ("repository")"#, as: Void.self),
            ]
        }
    }
#endif
