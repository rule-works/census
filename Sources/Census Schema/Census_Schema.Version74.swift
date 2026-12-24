#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version74 {}
    }

    extension Census_Schema.Version74 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "results" ADD COLUMN "unpassed" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "baselineResults" ADD COLUMN "unpassed" TEXT"#, as: Void.self),
            ]
        }
    }
#endif
