#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version75 {}
    }

    extension Census_Schema.Version75 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "timedMeasures" ADD COLUMN "load" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "timedMeasures" ADD COLUMN "before" BIGINT"#, as: Void.self),
                #sql(#"ALTER TABLE "timedMeasures" ADD COLUMN "factor" BIGINT"#, as: Void.self),
                #sql(#"ALTER TABLE "timedMeasures" ADD COLUMN "reached" BIGINT"#, as: Void.self),
                #sql(#"CREATE INDEX "timedMeasuresFactor" ON "timedMeasures" ("factor")"#, as: Void.self),
            ]
        }
    }
#endif
