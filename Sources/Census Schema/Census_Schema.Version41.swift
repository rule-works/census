#if Schema
    import SQL
    import SQL_Macros

    extension Census_Schema {
        enum Version41 {}
    }

    extension Census_Schema.Version41 {
        static var statements: [SQL.Expression<Void>] {
            [
                #sql(
                    """
                    CREATE TABLE "placementDepartures" (
                        "owner" TEXT NOT NULL,
                        "name" TEXT NOT NULL,
                        "visibility" TEXT NOT NULL,
                        "archived" BOOLEAN NOT NULL,
                        "description" TEXT,
                        "class" TEXT,
                        "readme" TEXT,
                        "platforms" TEXT,
                        "embeddedTarget" TEXT,
                        "upstream" TEXT,
                        "matches" TEXT,
                        "ci" TEXT,
                        "role" TEXT,
                        "latest" TEXT,
                        "organization" TEXT,
                        "layer" TEXT,
                        "tests" INTEGER,
                        "passing" INTEGER,
                        "differences" TEXT,
                        "tagged" TEXT,
                        "exceptions" TEXT,
                        "former" TEXT,
                        "at" TIMESTAMP WITH TIME ZONE NOT NULL,
                        "gone" TIMESTAMP WITH TIME ZONE NOT NULL
                    )
                    """,
                    as: Void.self
                ),
                #sql(
                    """
                    CREATE UNIQUE INDEX "placementDeparturesKey" ON "placementDepartures" ("owner", "name")
                    """,
                    as: Void.self
                ),
            ]
        }
    }
#endif
