#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version81 {}
    }

    extension Census_Schema.Version81 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    #"UPDATE "repositoryRevisions" SET "reader" = -"reader" WHERE "reader" > 0 AND "id" IN (SELECT "revision" FROM "partedTargets")"#,
                    as: Void.self
                )
            ]
        }
    }
#endif
