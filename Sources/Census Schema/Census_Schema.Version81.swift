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
                    #"CREATE TABLE "distinctFindings" ("id" INTEGER PRIMARY KEY, "rule" TEXT NOT NULL, "package" TEXT NOT NULL, "detail" TEXT NOT NULL, "remedy" TEXT, "remedyNamed" TEXT, "move" TEXT)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "distinctFindings" ("id", "rule", "package", "detail", "remedy", "remedyNamed", "move") SELECT row_number() OVER (ORDER BY "rule", "package", "detail"), "rule", "package", "detail", "remedy", "remedyNamed", "move" FROM (SELECT DISTINCT "rule", "package", "detail", "remedy", "remedyNamed", "move" FROM "runFindings") AS "findings""#,
                    as: Void.self
                ),
                #sql(
                    #"CREATE TABLE "runFindingsLinked" ("run" INTEGER NOT NULL REFERENCES "runs"("id") ON DELETE CASCADE, "finding" INTEGER NOT NULL REFERENCES "distinctFindings"("id"))"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "runFindingsLinked" ("run", "finding") SELECT "held"."run", "kept"."id" FROM "runFindings" AS "held" JOIN "distinctFindings" AS "kept" ON "kept"."rule" = "held"."rule" AND "kept"."package" = "held"."package" AND "kept"."detail" = "held"."detail" AND "kept"."remedy" IS NOT DISTINCT FROM "held"."remedy" AND "kept"."remedyNamed" IS NOT DISTINCT FROM "held"."remedyNamed" AND "kept"."move" IS NOT DISTINCT FROM "held"."move""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "runFindings""#, as: Void.self),
                #sql(#"ALTER TABLE "runFindingsLinked" RENAME TO "runFindings""#, as: Void.self),
                #sql(#"CREATE INDEX "runFindingsRun" ON "runFindings" ("run")"#, as: Void.self),
                #sql(#"CREATE INDEX "runFindingsFinding" ON "runFindings" ("finding")"#, as: Void.self),
            ]
        }
    }
#endif
