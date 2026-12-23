#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version65 {}
    }

    extension Census_Schema.Version65 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "members" ADD COLUMN "passes" TEXT NOT NULL DEFAULT ''"#, as: Void.self),
                #sql(#"ALTER TABLE "runFindings" ADD COLUMN "move" TEXT"#, as: Void.self),
            ]
        }
    }
#endif
