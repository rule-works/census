#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version57 {}
    }

    extension Census_Schema.Version57 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "memberCalls" ADD COLUMN "type" TEXT NOT NULL DEFAULT ''"#, as: Void.self)
            ]
        }
    }
#endif
