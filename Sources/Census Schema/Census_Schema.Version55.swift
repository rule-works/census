#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version55 {}
    }

    extension Census_Schema.Version55 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "members" ADD COLUMN "isWrittenOut" BOOLEAN NOT NULL DEFAULT FALSE"#, as: Void.self),
                #sql(#"ALTER TABLE "members" ADD COLUMN "isLiteral" BOOLEAN NOT NULL DEFAULT FALSE"#, as: Void.self),
            ]
        }
    }
#endif
