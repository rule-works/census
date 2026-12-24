#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version68 {}
    }

    extension Census_Schema.Version68 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "checks" ADD COLUMN "tests" INTEGER"#, as: Void.self),
                #sql(#"ALTER TABLE "checks" ADD COLUMN "passed" INTEGER"#, as: Void.self),
                #sql(#"ALTER TABLE "checks" ADD COLUMN "untested" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "results" ADD COLUMN "passed" INTEGER"#, as: Void.self),
                #sql(#"ALTER TABLE "results" ADD COLUMN "untested" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "baselineResults" ADD COLUMN "passed" INTEGER"#, as: Void.self),
                #sql(#"ALTER TABLE "baselineResults" ADD COLUMN "untested" TEXT"#, as: Void.self),
            ]
        }
    }
#endif
