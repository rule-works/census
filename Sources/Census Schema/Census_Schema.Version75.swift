#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version75 {}
    }

    extension Census_Schema.Version75 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"CREATE TABLE "launches" ("repository" TEXT NOT NULL PRIMARY KEY, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#, as: Void.self)
            ]
        }
    }
#endif
