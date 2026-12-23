#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version63 {}
    }

    extension Census_Schema.Version63 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "runFindings" ADD COLUMN "remedy" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "runFindings" ADD COLUMN "remedyNamed" TEXT"#, as: Void.self),
            ]
        }
    }
#endif
