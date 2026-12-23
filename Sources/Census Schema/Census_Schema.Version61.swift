#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version61 {}
    }

    extension Census_Schema.Version61 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "allocationGrowth" ADD COLUMN "budget" BIGINT"#, as: Void.self)
            ]
        }
    }
#endif
