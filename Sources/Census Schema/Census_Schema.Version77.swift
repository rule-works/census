#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version77 {}
    }

    extension Census_Schema.Version77 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(#"ALTER TABLE "placements" ADD COLUMN "later" TEXT"#, as: Void.self),
                #sql(#"ALTER TABLE "placementDepartures" ADD COLUMN "later" TEXT"#, as: Void.self),
                #sql(
                    #"CREATE TABLE "documentLinks" ("document" INTEGER NOT NULL, "relation" TEXT NOT NULL, "later" INTEGER NOT NULL, PRIMARY KEY ("document", "relation", "later"))"#,
                    as: Void.self
                ),
                #sql(#"CREATE TABLE "documentIndexes" ("name" TEXT PRIMARY KEY, "at" TIMESTAMP WITH TIME ZONE NOT NULL)"#, as: Void.self),
            ]
        }
    }
#endif
