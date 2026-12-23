#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version66 {}
    }

    extension Census_Schema.Version66 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "name", "isNested", "isFixture", "tools" FROM "packages" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "packages""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "packages" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "name" TEXT NOT NULL, "isNested" BOOLEAN NOT NULL, "isFixture" BOOLEAN NOT NULL, "tools" TEXT NOT NULL, PRIMARY KEY ("revision", "package"))"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "packages" ("revision", "package", "name", "isNested", "isFixture", "tools") SELECT "revision", "package", "name", "isNested", "isFixture", "tools" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "identity", "kind", "location", "requirement", "traits", "repository", "conditions" FROM "packageDependencies" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "packageDependencies""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "packageDependencies" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "identity" TEXT NOT NULL, "kind" TEXT NOT NULL, "location" TEXT NOT NULL, "requirement" TEXT NOT NULL, "traits" TEXT NOT NULL, "repository" TEXT, "conditions" TEXT NOT NULL DEFAULT '[]')"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "packageDependencies" ("revision", "package", "identity", "kind", "location", "requirement", "traits", "repository", "conditions") SELECT "revision", "package", "identity", "kind", "location", "requirement", "traits", "repository", "conditions" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE UNIQUE INDEX "packageDependenciesKey" ON "packageDependencies" ("revision", "package", "identity")"#, as: Void.self),
                #sql(#"CREATE INDEX "packageDependenciesRepository" ON "packageDependencies" ("repository")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "name", "enables" FROM "packageTraits" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "packageTraits""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "packageTraits" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "name" TEXT NOT NULL, "enables" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "packageTraits" ("revision", "package", "name", "enables") SELECT "revision", "package", "name", "enables" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE UNIQUE INDEX "packageTraitsKey" ON "packageTraits" ("revision", "package", "name")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "name", "kind", "library", "targets" FROM "products" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "products""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "products" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "name" TEXT NOT NULL, "kind" TEXT NOT NULL, "library" TEXT, "targets" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "products" ("revision", "package", "name", "kind", "library", "targets") SELECT "revision", "package", "name", "kind", "library", "targets" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE UNIQUE INDEX "productsKey" ON "products" ("revision", "package", "name")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "name", "kind", "path", "files", "lines", "concept", "exposed", "members", "gates", "reads" FROM "targets" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "targets""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "targets" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "name" TEXT NOT NULL, "kind" TEXT NOT NULL, "path" TEXT, "files" INTEGER NOT NULL, "lines" INTEGER NOT NULL, "concept" TEXT NOT NULL, "exposed" BOOLEAN NOT NULL, "members" INTEGER NOT NULL, "gates" TEXT NOT NULL DEFAULT '[]', "reads" TEXT NOT NULL DEFAULT '[]')"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "targets" ("revision", "package", "name", "kind", "path", "files", "lines", "concept", "exposed", "members", "gates", "reads") SELECT "revision", "package", "name", "kind", "path", "files", "lines", "concept", "exposed", "members", "gates", "reads" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE UNIQUE INDEX "targetsKey" ON "targets" ("revision", "package", "name")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "target", "kind", "name", "provider", "platforms", "traits" FROM "targetDependencies" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "targetDependencies""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "targetDependencies" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "kind" TEXT NOT NULL, "name" TEXT NOT NULL, "provider" TEXT, "platforms" TEXT NOT NULL, "traits" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "targetDependencies" ("revision", "package", "target", "kind", "name", "provider", "platforms", "traits") SELECT "revision", "package", "target", "kind", "name", "provider", "platforms", "traits" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE INDEX "targetDependenciesPackage" ON "targetDependencies" ("revision", "package", "target")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "target", "path", "kind", "cases", "requirements", "concept", "enclosing", "claimed", "shape", "isFrozen", "staysUnfrozen", "layout" FROM "declarations" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "declarations""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "declarations" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "path" TEXT NOT NULL, "kind" TEXT NOT NULL, "cases" INTEGER, "requirements" TEXT NOT NULL, "concept" TEXT NOT NULL, "enclosing" TEXT NOT NULL, "claimed" BOOLEAN NOT NULL, "shape" TEXT NOT NULL DEFAULT '', "isFrozen" BOOLEAN NOT NULL DEFAULT FALSE, "staysUnfrozen" BOOLEAN NOT NULL DEFAULT FALSE, "layout" TEXT NOT NULL DEFAULT '')"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "declarations" ("revision", "package", "target", "path", "kind", "cases", "requirements", "concept", "enclosing", "claimed", "shape", "isFrozen", "staysUnfrozen", "layout") SELECT "revision", "package", "target", "path", "kind", "cases", "requirements", "concept", "enclosing", "claimed", "shape", "isFrozen", "staysUnfrozen", "layout" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE INDEX "declarationsTarget" ON "declarations" ("revision", "package", "target")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "target", "module", "access", "isExported", "attributes", "condition", "files" FROM "imports" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "imports""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "imports" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "module" TEXT NOT NULL, "access" TEXT, "isExported" BOOLEAN NOT NULL, "attributes" TEXT NOT NULL, "condition" TEXT NOT NULL, "files" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "imports" ("revision", "package", "target", "module", "access", "isExported", "attributes", "condition", "files") SELECT "revision", "package", "target", "module", "access", "isExported", "attributes", "condition", "files" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE INDEX "importsPackage" ON "imports" ("revision", "package", "target")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "target", "owner", "name", "type", "reason", "file", "line" FROM "locks" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "locks""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "locks" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "owner" TEXT NOT NULL, "name" TEXT NOT NULL, "type" TEXT NOT NULL, "reason" TEXT NOT NULL, "file" TEXT NOT NULL, "line" INTEGER NOT NULL)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "locks" ("revision", "package", "target", "owner", "name", "type", "reason", "file", "line") SELECT "revision", "package", "target", "owner", "name", "type", "reason", "file", "line" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE INDEX "locksRevision" ON "locks" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "target", "declaration", "highest" FROM "generalBodies" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "generalBodies""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "generalBodies" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "declaration" TEXT NOT NULL, "highest" TEXT)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "generalBodies" ("revision", "package", "target", "declaration", "highest") SELECT "revision", "package", "target", "declaration", "highest" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE INDEX "generalBodiesRevision" ON "generalBodies" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "target", "parts" FROM "partedTargets" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "partedTargets""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "partedTargets" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "parts" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "partedTargets" ("revision", "package", "target", "parts") SELECT "revision", "package", "target", "parts" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE INDEX "partedTargetsRevision" ON "partedTargets" ("revision")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "target", "declaration", "digest" FROM "bodyDigests" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "bodyDigests""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "bodyDigests" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "declaration" TEXT NOT NULL, "digest" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "bodyDigests" ("revision", "package", "target", "declaration", "digest") SELECT "revision", "package", "target", "declaration", "digest" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE INDEX "bodyDigestsRevision" ON "bodyDigests" ("revision")"#, as: Void.self),
                #sql(#"CREATE INDEX "bodyDigestsDigest" ON "bodyDigests" ("digest")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "target", "declaration", "kind", "digest" FROM "bodyPassages" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "bodyPassages""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "bodyPassages" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "target" TEXT NOT NULL, "declaration" TEXT NOT NULL, "kind" TEXT NOT NULL, "digest" TEXT NOT NULL)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "bodyPassages" ("revision", "package", "target", "declaration", "kind", "digest") SELECT "revision", "package", "target", "declaration", "kind", "digest" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE INDEX "bodyPassagesRevision" ON "bodyPassages" ("revision")"#, as: Void.self),
                #sql(#"CREATE INDEX "bodyPassagesDigest" ON "bodyPassages" ("digest")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "kept" AS SELECT "revision", "package", "reason", "isFixture" FROM "failures" WHERE "revision" IN (SELECT "id" FROM "repositoryRevisions" WHERE EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "failures""#, as: Void.self),
                #sql(
                    #"CREATE TABLE "failures" ("revision" INTEGER NOT NULL REFERENCES "repositoryRevisions"("id") ON DELETE CASCADE, "package" TEXT NOT NULL, "reason" TEXT NOT NULL, "isFixture" BOOLEAN NOT NULL)"#,
                    as: Void.self
                ),
                #sql(
                    #"INSERT INTO "failures" ("revision", "package", "reason", "isFixture") SELECT "revision", "package", "reason", "isFixture" FROM "kept""#,
                    as: Void.self
                ),
                #sql(#"DROP TABLE "kept""#, as: Void.self),
                #sql(#"CREATE INDEX "failuresPackage" ON "failures" ("revision", "package")"#, as: Void.self),
                #sql(
                    #"DELETE FROM "repositoryRevisions" WHERE NOT (EXISTS (SELECT 1 FROM "runMembers" WHERE "runMembers"."revision" = "repositoryRevisions"."id") OR (EXISTS (SELECT 1 FROM "placements" WHERE "placements"."owner" || '/' || lower("placements"."name") = lower("repositoryRevisions"."repository") AND "placements"."baseline" = "repositoryRevisions"."head") AND NOT EXISTS (SELECT 1 FROM "repositoryRevisions" AS "later" WHERE lower("later"."repository") = lower("repositoryRevisions"."repository") AND "later"."head" = "repositoryRevisions"."head" AND "later"."id" > "repositoryRevisions"."id")))"#,
                    as: Void.self
                ),
            ]
        }
    }
#endif
