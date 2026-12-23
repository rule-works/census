#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version54 {}
    }

    extension Census_Schema.Version54 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    """
                    CREATE TABLE "writtenDeclarations" (
                        "revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE,
                        "package" TEXT NOT NULL,
                        "target" TEXT NOT NULL,
                        "path" TEXT NOT NULL,
                        "kind" TEXT NOT NULL,
                        "access" TEXT NOT NULL,
                        "generics" TEXT NOT NULL,
                        "associated" TEXT NOT NULL,
                        "cases" INTEGER,
                        "stored" INTEGER NOT NULL,
                        "inherits" TEXT NOT NULL,
                        "aliased" TEXT NOT NULL,
                        "isInExtension" BOOLEAN NOT NULL,
                        "isFrozen" BOOLEAN NOT NULL,
                        "staysUnfrozen" BOOLEAN NOT NULL,
                        "requirements" TEXT NOT NULL,
                        "module" TEXT NOT NULL,
                        "condition" TEXT NOT NULL,
                        "file" TEXT NOT NULL,
                        "line" INTEGER NOT NULL,
                        "lastLine" INTEGER NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "writtenDeclarationsRevision" ON "writtenDeclarations" ("revision")"#, as: Void.self),
                #sql(
                    """
                    CREATE TABLE "members" (
                        "revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE,
                        "package" TEXT NOT NULL,
                        "target" TEXT NOT NULL,
                        "owner" TEXT NOT NULL,
                        "isInExtension" BOOLEAN NOT NULL,
                        "kind" TEXT NOT NULL,
                        "name" TEXT NOT NULL,
                        "access" TEXT NOT NULL,
                        "isStatic" BOOLEAN NOT NULL,
                        "isMutating" BOOLEAN NOT NULL,
                        "isAsync" BOOLEAN NOT NULL,
                        "thrown" TEXT NOT NULL,
                        "generics" TEXT NOT NULL,
                        "parameters" TEXT NOT NULL,
                        "names" TEXT NOT NULL,
                        "defaults" TEXT NOT NULL,
                        "result" TEXT NOT NULL,
                        "isStored" BOOLEAN NOT NULL,
                        "hasLogic" BOOLEAN NOT NULL,
                        "digest" TEXT NOT NULL,
                        "condition" TEXT NOT NULL,
                        "file" TEXT NOT NULL,
                        "line" INTEGER NOT NULL,
                        "lastLine" INTEGER NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "membersRevision" ON "members" ("revision")"#, as: Void.self),
                #sql(
                    """
                    CREATE TABLE "extensions" (
                        "revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE,
                        "package" TEXT NOT NULL,
                        "target" TEXT NOT NULL,
                        "extended" TEXT NOT NULL,
                        "module" TEXT NOT NULL,
                        "conformances" TEXT NOT NULL,
                        "requirements" TEXT NOT NULL,
                        "surface" INTEGER NOT NULL,
                        "nested" INTEGER NOT NULL,
                        "condition" TEXT NOT NULL,
                        "file" TEXT NOT NULL,
                        "line" INTEGER NOT NULL,
                        "lastLine" INTEGER NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "extensionsRevision" ON "extensions" ("revision")"#, as: Void.self),
                #sql(
                    """
                    CREATE TABLE "memberUses" (
                        "revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE,
                        "package" TEXT NOT NULL,
                        "target" TEXT NOT NULL,
                        "name" TEXT NOT NULL,
                        "count" INTEGER NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "memberUsesRevision" ON "memberUses" ("revision")"#, as: Void.self),
                #sql(
                    """
                    CREATE TABLE "memberCalls" (
                        "revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE,
                        "package" TEXT NOT NULL,
                        "target" TEXT NOT NULL,
                        "from" TEXT NOT NULL,
                        "member" TEXT NOT NULL,
                        "name" TEXT NOT NULL,
                        "file" TEXT NOT NULL,
                        "count" INTEGER NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "memberCallsRevision" ON "memberCalls" ("revision")"#, as: Void.self),
                #sql(
                    """
                    CREATE TABLE "typeReferences" (
                        "revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE,
                        "package" TEXT NOT NULL,
                        "target" TEXT NOT NULL,
                        "from" TEXT NOT NULL,
                        "member" TEXT NOT NULL,
                        "module" TEXT NOT NULL,
                        "chain" TEXT NOT NULL,
                        "position" TEXT NOT NULL,
                        "isGeneric" BOOLEAN NOT NULL,
                        "count" INTEGER NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "typeReferencesRevision" ON "typeReferences" ("revision")"#, as: Void.self),
                #sql(
                    """
                    CREATE TABLE "resolvedReferences" (
                        "revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE,
                        "package" TEXT NOT NULL,
                        "target" TEXT NOT NULL,
                        "from" TEXT NOT NULL,
                        "member" TEXT NOT NULL,
                        "position" TEXT NOT NULL,
                        "type" TEXT NOT NULL,
                        "declaringPackage" TEXT NOT NULL,
                        "declaringTarget" TEXT NOT NULL,
                        "isAmbiguous" BOOLEAN NOT NULL,
                        "count" INTEGER NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(#"CREATE INDEX "resolvedReferencesRevision" ON "resolvedReferences" ("revision")"#, as: Void.self),
            ]
        }
    }
#endif
