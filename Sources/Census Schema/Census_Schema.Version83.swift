#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version83 {}
    }

    extension Census_Schema.Version83 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "members" ADD COLUMN "isSynthesizable" BOOLEAN"#, as: Void.self)
            ]
        }
    }
#endif
