#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version66 {}
    }

    extension Census_Schema.Version66 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "bodyDigests" ADD COLUMN "words" TEXT NOT NULL DEFAULT ''"#, as: Void.self)
            ]
        }
    }
#endif
