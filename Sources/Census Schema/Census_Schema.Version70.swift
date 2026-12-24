#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version70 {}
    }

    extension Census_Schema.Version70 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "repositoryRevisions" ADD COLUMN "content" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "repositoryRevisions" ADD COLUMN "named" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "repositoryRevisions" ADD COLUMN "tested" TEXT"#, as: Void.self),
                #sql(#"UPDATE "repositoryRevisions" SET "reader" = -"reader" WHERE "reader" > 0"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "measured" ("repository" TEXT NOT NULL, "kind" TEXT NOT NULL, "key" TEXT NOT NULL, "head" TEXT NOT NULL, "content" TEXT NOT NULL, "beneath" TEXT NOT NULL, "outside" TEXT NOT NULL, "compiler" TEXT NOT NULL, "machine" TEXT NOT NULL, "judge" TEXT NOT NULL, "state" TEXT NOT NULL, "detail" TEXT NOT NULL, "tests" INTEGER, "passed" INTEGER, "untested" TEXT, "run" TEXT NOT NULL, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#,
                    as: Void.self
                ),
                #sql(#"CREATE UNIQUE INDEX "measuredKey" ON "measured" ("repository", "kind", "key")"#, as: Void.self),
                #sql(#"CREATE INDEX "measuredKeys" ON "measured" ("key")"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "standings" ("repository" TEXT PRIMARY KEY, "head" TEXT NOT NULL, "state" TEXT NOT NULL, "failed" TEXT NOT NULL, "waiting" TEXT NOT NULL, "beneath" TEXT NOT NULL, "readied" TIMESTAMP WITH TIME ZONE)"#,
                    as: Void.self
                ),
            ]
        }
    }
#endif
