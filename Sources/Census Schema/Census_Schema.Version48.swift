#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version48 {}
    }

    extension Census_Schema.Version48 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "runCatalogue" ADD COLUMN "computed" TEXT"#, as: Void.self)
            ]
        }
    }
#endif
