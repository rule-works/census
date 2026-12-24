#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version73 {}
    }

    extension Census_Schema.Version73 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    #"CREATE TABLE "typeReferencesDistinct" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "from" TEXT NOT NULL, "member" TEXT NOT NULL DEFAULT '', "module" TEXT NOT NULL DEFAULT '', "chain" TEXT NOT NULL, "position" TEXT NOT NULL DEFAULT '', "isGeneric" BOOLEAN NOT NULL DEFAULT FALSE, "count" INTEGER NOT NULL DEFAULT 1)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "typeReferencesDistinct" ("revision", "package", "target", "from", "chain") SELECT DISTINCT "revision", "package", "target", "from", "chain" FROM "typeReferences""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "typeReferences""#, as: Void.self),
                #sql(#"ALTER TABLE "typeReferencesDistinct" RENAME TO "typeReferences""#, as: Void.self),
                #sql(#"CREATE INDEX "typeReferencesRevision" ON "typeReferences" ("revision")"#, as: Void.self),
            ]
        }
    }
#endif
