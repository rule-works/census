#if Schema
    import Census_Schema
    import File_System
    import ISO_9075_Information_Schema
    import SQL
    import SQL_Macros
    import SQL_Migrations
    import SQL_Test_Support
    import SQLite
    import SQLite_SQL
    import Testing

    @Suite(.timeLimit(.minutes(1))) struct `Census_Schema Tests` {
        @Test func `a fresh SQLite database holds the recorded schema`() async throws {
            let database = try SQLite.Database()
            try await Census_Schema::Census_Schema.migrator().migrate(database)
            let schema = try await database.schema()
            let snapshot = File.Path("\(Self.root)/Tests/Census Schema Tests/__Snapshots__/schema.txt")
            let recorded = Self.text(at: snapshot) ?? ""
            let violations = SQL_Test_Support::Laws.violations(of: schema, snapshot: recorded, ignoring: ["_sql_migrations"])
            if !violations.isEmpty {
                try File(snapshot).write.atomic(ISO.`9075`.Schema(tables: schema.tables.filter { $0.name != "_sql_migrations" }).description)
            }
            #expect(violations.isEmpty, "the schema changed: __Snapshots__/schema.txt is re-recorded; commit it")
        }

        @Test func `the lock names every migration in the order it runs, and none has changed since`() async throws {
            let locked = try #require(Self.text(at: File.Path("\(Self.root)/Sources/Census Schema/Migrations.lock")))
            let migrator = Census_Schema::Census_Schema.migrator(for: SQL.Recording.self)
            let violations = try await SQL_Test_Support::Laws.violations(of: migrator, locked: locked)
            let lock = try await SQL_Test_Support::Laws.lock(of: migrator)
            #expect(violations.isEmpty, "Migrations.lock should read:\n\(lock)")
        }

        @Test func `the indexes the rules' plans rest on hold their columns`() async throws {
            let database = try SQLite.Database()
            try await Census_Schema::Census_Schema.migrator().migrate(database)
            let columns = try await database.read { connection in
                try #sql(
                    """
                    SELECT "name" || ': ' || "sql" FROM "sqlite_master"
                    WHERE "name" IN ('packageDependenciesRepository', 'declarationsTarget') ORDER BY 1
                    """,
                    as: Swift.String.self
                )
                .fetch.all(connection)
            }
            #expect(columns.count == 2)
            #expect(columns.first?.hasSuffix(#"("revision", "package", "target")"#) == true)
            #expect(columns.last?.hasSuffix(#"ON "packageDependencies" ("repository")"#) == true)
        }

        @Test func `migrating twice changes nothing`() async throws {
            let database = try SQLite.Database()
            try await Census_Schema::Census_Schema.migrator().migrate(database)
            try await Census_Schema::Census_Schema.migrator().migrate(database)
        }

        @Test func `version 70 leaves every held revision to be read again, two readings of one head included`() async throws {
            let database = try SQLite.Database()
            try await Census_Schema::Census_Schema.migrator().migrate(database, before: "Census 70")
            try await database.write { connection in
                try #sql(
                    #"INSERT INTO "repositoryRevisions" ("id", "repository", "concept", "head", "reader", "dirty") VALUES (1, 'stack/alpha', 'alpha', 'a', 23, 0), (2, 'stack/alpha', 'alpha', 'a', 24, 0)"#,
                    as: Void.self
                )
                .execute(connection)
            }
            try await Census_Schema::Census_Schema.migrator().migrate(database)
            let readers = try await database.read { connection in
                try #sql(#"SELECT "reader" FROM "repositoryRevisions" ORDER BY "id""#, as: Swift.Int.self).fetch.all(connection)
            }
            #expect(readers == [-23, -24])
        }

        @Test func `version 64 keeps each stated atom and composition apart and states neither any more`() async throws {
            let database = try SQLite.Database()
            try await Census_Schema::Census_Schema.migrator().migrate(database, before: "Census 64")
            try await database.write { connection in
                for (name, stated) in [("'alpha'", "'atom'"), ("'beta'", "'composition'"), ("'iso-1'", "'standard'"), ("'gamma'", "NULL")] {
                    try #sql(
                        #"INSERT INTO "placements" ("owner", "name", "visibility", "archived", "class", "at") VALUES ('stack', \#(raw: name), 'public', 0, \#(raw: stated), 0)"#,
                        as: Void.self
                    )
                    .execute(connection)
                }
                try #sql(#"INSERT INTO "runs" ("id", "name", "at") VALUES (1, 'one', 0), (2, 'two', 0)"#, as: Void.self).execute(connection)
            }
            try await Census_Schema::Census_Schema.migrator().migrate(database)
            let (kept, stated, unsettled) = try await database.read { connection in
                (
                    try #sql(#"SELECT "name" || ': ' || "class" FROM "placementClasses" ORDER BY 1"#, as: Swift.String.self).fetch.all(connection),
                    try #sql(#"SELECT "name" || ': ' || COALESCE("class", 'none') FROM "placements" ORDER BY 1"#, as: Swift.String.self).fetch.all(connection),
                    try #sql(#"SELECT "run" FROM "runUnsettled""#, as: Swift.Int.self).fetch.all(connection)
                )
            }
            #expect(kept == ["alpha: atom", "beta: composition"])
            #expect(stated == ["alpha: none", "beta: none", "gamma: none", "iso-1: standard"])
            #expect(unsettled == [2])
        }

        static var root: Swift.String {
            Swift.String(#filePath).split(omittingEmptySubsequences: false) { $0 == "/" || $0 == "\\" }.dropLast(3).joined(separator: "/")
        }

        static func text(at path: File.Path) -> Swift.String? {
            do throws(Either<File.System.Read.Full.Error, Never>) {
                return try File(path).read.full { view in
                    var storage = [Swift.UInt8]()
                    storage.reserveCapacity(view.count)
                    for index in view.indices { storage.append(view[index].bitPattern) }
                    return Swift.String(decoding: storage, as: Swift.UTF8.self)
                }
            } catch {
                return nil
            }
        }
    }
#endif
