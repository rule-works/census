#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version82 {}
    }

    extension Census_Schema.Version82 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    #"CREATE TABLE "mentionFiles" ("id" INTEGER PRIMARY KEY, "revision" INTEGER NOT NULL, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "file" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "mentionFiles" ("id", "revision", "package", "target", "file") SELECT row_number() OVER (ORDER BY "revision", "package", "target", "file"), "revision", "package", "target", "file" FROM "mentions" GROUP BY "revision", "package", "target", "file""#,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "mentionFilesRevision" ON "mentionFiles" ("revision")"#, as: Void.self),
                #sql(#"CREATE TABLE "mentionsFiled" ("file" INTEGER NOT NULL, "name" TEXT NOT NULL, "lines" TEXT NOT NULL)"#, as: Void.self),
                #sql(
                    #"INSERT INTO "mentionsFiled" ("file", "name", "lines") SELECT "kept"."id", "held"."name", "held"."lines" FROM "mentions" AS "held" JOIN "mentionFiles" AS "kept" ON "kept"."revision" = "held"."revision" AND "kept"."package" = "held"."package" AND "kept"."target" = "held"."target" AND "kept"."file" = "held"."file""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "mentions""#, as: Void.self),
                #sql(#"ALTER TABLE "mentionsFiled" RENAME TO "mentions""#, as: Void.self),
                #sql(#"CREATE INDEX "mentionsFile" ON "mentions" ("file")"#, as: Void.self),
                #sql(#"CREATE INDEX "mentionsName" ON "mentions" ("name")"#, as: Void.self),
            ]
        }
    }
#endif
