#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version79 {}
    }

    extension Census_Schema.Version79 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    #"CREATE TABLE "standingSettings" ("kind" TEXT PRIMARY KEY, "compiler" TEXT NOT NULL, "machine" TEXT NOT NULL, "judge" TEXT NOT NULL, "outside" TEXT NOT NULL, "apart" TEXT NOT NULL, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                )
            ]
        }
    }
#endif
