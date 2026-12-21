#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version43 {}
    }

    extension Census_Schema.Version43 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "coverages" ADD COLUMN "generated" INTEGER NOT NULL DEFAULT 0"#, as: Void.self),
                #sql(
                    """
                    UPDATE "coverages" SET "generated" = (
                        SELECT COUNT(*) FROM "coverageFunctions"
                        WHERE "coverageFunctions"."repository" = "coverages"."repository" AND "coverageFunctions"."state" = 'generated'
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"DELETE FROM "coverageFunctions" WHERE "state" = 'generated'"#, as: Void.self),
            ]
        }
    }
#endif
