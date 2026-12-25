#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version78 {}
    }

    extension Census_Schema.Version78 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "placements" ADD COLUMN "baselines" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "placementDepartures" ADD COLUMN "baselines" TEXT"#, as: Void.self),
                #sql(
                    #"UPDATE "placements" SET "baselines" = '[{' || CASE WHEN "matches" IS NULL THEN '' ELSE '"version":"' || "matches" || '",' END || '"commit":"' || "baseline" || '"}]' WHERE "baseline" IS NOT NULL"#,
                    as: Void.self
                ),
                #sql(
                    #"UPDATE "placementDepartures" SET "baselines" = '[{' || CASE WHEN "matches" IS NULL THEN '' ELSE '"version":"' || "matches" || '",' END || '"commit":"' || "baseline" || '"}]' WHERE "baseline" IS NOT NULL"#,
                    as: Void.self
                ),
            ]
        }
    }
#endif
