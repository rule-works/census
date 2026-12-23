#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version59 {}
    }

    extension Census_Schema.Version59 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    """
                    CREATE TABLE "interfaceShifts" (
                        "repository" TEXT NOT NULL,
                        "at" TIMESTAMP WITH TIME ZONE NOT NULL,
                        "module" TEXT NOT NULL,
                        "kind" TEXT NOT NULL,
                        "name" TEXT NOT NULL,
                        "declaration" TEXT NOT NULL,
                        "count" INTEGER NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "interfaceShiftsAt" ON "interfaceShifts" ("repository", "at")"#, as: Void.self),
            ]
        }
    }
#endif
