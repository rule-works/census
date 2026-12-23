#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version58 {}
    }

    extension Census_Schema.Version58 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "members" ADD COLUMN "isWrittenOut" BOOLEAN NOT NULL DEFAULT FALSE"#, as: Void.self),
                #sql(#"ALTER TABLE "members" ADD COLUMN "isLiteral" BOOLEAN NOT NULL DEFAULT FALSE"#, as: Void.self),
            ]
        }
    }
#endif
