#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version71 {}
    }

    extension Census_Schema.Version71 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    #"CREATE TABLE "memberCallsDistinct" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "from" TEXT NOT NULL DEFAULT '', "member" TEXT NOT NULL DEFAULT '', "name" TEXT NOT NULL, "file" TEXT NOT NULL DEFAULT '', "count" INTEGER NOT NULL DEFAULT 1, "type" TEXT NOT NULL DEFAULT '')"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "memberCallsDistinct" ("revision", "package", "target", "name") SELECT DISTINCT "revision", "package", "target", "name" FROM "memberCalls""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "memberCalls""#, as: Void.self),
                #sql(#"ALTER TABLE "memberCallsDistinct" RENAME TO "memberCalls""#, as: Void.self),
                #sql(#"CREATE INDEX "memberCallsRevision" ON "memberCalls" ("revision")"#, as: Void.self),
            ]
        }
    }
#endif
