#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version65 {}
    }

    extension Census_Schema.Version65 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"DELETE FROM "runMembers" WHERE "run" < (SELECT max("id") FROM "runs")"#, as: Void.self),
                #sql(
                    #"DELETE FROM "runs" WHERE "id" < (SELECT max("id") FROM "runs") AND NOT EXISTS (SELECT 1 FROM "runDerived" WHERE "runDerived"."run" = "runs"."id")"#,
                    as: Void.self
                ),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "target", "file", "name", "lines" FROM "mentions" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "mentions""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "mentions" ("revision" INTEGER NOT NULL, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "file" TEXT NOT NULL, "name" TEXT NOT NULL, "lines" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "mentions" ("revision", "package", "target", "file", "name", "lines") SELECT "revision", "package", "target", "file", "name", "lines" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE INDEX "mentionsName" ON "mentions" ("name", "revision")"#, as: Void.self),
                #sql(#"CREATE INDEX "mentionsRevision" ON "mentions" ("revision")"#, as: Void.self),
            ]
        }
    }
#endif
