#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version72 {}
    }

    extension Census_Schema.Version72 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    #"CREATE TABLE "resolvedReferencesDistinct" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "from" TEXT NOT NULL, "member" TEXT NOT NULL DEFAULT '', "position" TEXT NOT NULL DEFAULT '', "type" TEXT NOT NULL, "declaringPackage" TEXT NOT NULL, "declaringTarget" TEXT NOT NULL, "isAmbiguous" BOOLEAN NOT NULL DEFAULT FALSE, "count" INTEGER NOT NULL DEFAULT 1)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "resolvedReferencesDistinct" ("revision", "package", "target", "from", "type", "declaringPackage", "declaringTarget") SELECT DISTINCT "revision", "package", "target", "from", "type", "declaringPackage", "declaringTarget" FROM "resolvedReferences""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "resolvedReferences""#, as: Void.self),
                #sql(#"ALTER TABLE "resolvedReferencesDistinct" RENAME TO "resolvedReferences""#, as: Void.self),
                #sql(#"CREATE INDEX "resolvedReferencesRevision" ON "resolvedReferences" ("revision")"#, as: Void.self),
            ]
        }
    }
#endif
