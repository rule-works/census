#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version49 {}
    }

    extension Census_Schema.Version49 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"DELETE FROM "ruleZeros" WHERE "rule" = 'unlinked parts'"#, as: Void.self)
            ]
        }
    }
#endif
