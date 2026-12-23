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

        @Test func `versions 65 and 66 leave the facts of the newest run and of a baseline, and no run without members or answers`() async throws {
            let database = try SQLite.Database()
            let migrator = Census_Schema::Census_Schema.migrator(for: SQLite.Database.self)
            try await migrator.migrate(database, before: "Census 65")
            try await database.write { connection in
                for run in 1...3 {
                    try #sql(#"INSERT INTO "runs" ("id", "name", "at") VALUES (\#(run), 'run', '2026-12-23 00:00:00')"#, as: Void.self).execute(connection)
                }
                try #sql(#"INSERT INTO "runDerived" ("run") VALUES (2)"#, as: Void.self).execute(connection)
                try #sql(
                    #"INSERT INTO "placements" ("owner", "name", "visibility", "archived", "at", "baseline") VALUES ('stack', 'Fork', 'public', FALSE, '2026-12-23 00:00:00', 'base')"#,
                    as: Void.self
                )
                .execute(connection)
                for (id, repository, head, reader) in [(1, "stack/a", "one", 1), (2, "stack/a", "one", 2), (3, "stack/a", "two", 2), (4, "stack/Fork", "base", 1), (5, "stack/Fork", "base", 2)] {
                    try #sql(
                        #"INSERT INTO "repositoryRevisions" ("id", "repository", "concept", "head", "reader", "dirty") VALUES (\#(id), \#(repository), 'c', \#(head), \#(reader), FALSE)"#,
                        as: Void.self
                    )
                    .execute(connection)
                    try #sql(#"INSERT INTO "failures" ("revision", "package", "reason", "isFixture") VALUES (\#(id), 'p', 'r', FALSE)"#, as: Void.self).execute(connection)
                    try #sql(#"INSERT INTO "mentions" ("revision", "package", "target", "file", "name", "lines") VALUES (\#(id), 'p', 't', 'f', 'n', 'l')"#, as: Void.self)
                        .execute(connection)
                }
                for (run, revision) in [(1, 1), (2, 2), (3, 3)] {
                    try #sql(#"INSERT INTO "runMembers" ("run", "revision", "organization") VALUES (\#(run), \#(revision), 'stack')"#, as: Void.self).execute(connection)
                }
            }
            try await migrator.migrate(database)
            let held = try await database.read { connection in
                try [
                    #sql(#"SELECT "id" FROM "runs" ORDER BY 1"#, as: Swift.Int.self).fetch.all(connection),
                    #sql(#"SELECT "run" FROM "runMembers" ORDER BY 1"#, as: Swift.Int.self).fetch.all(connection),
                    #sql(#"SELECT "id" FROM "repositoryRevisions" ORDER BY 1"#, as: Swift.Int.self).fetch.all(connection),
                    #sql(#"SELECT "revision" FROM "failures" ORDER BY 1"#, as: Swift.Int.self).fetch.all(connection),
                    #sql(#"SELECT "revision" FROM "mentions" ORDER BY 1"#, as: Swift.Int.self).fetch.all(connection),
                ]
            }
            #expect(held == [[2, 3], [3], [3, 5], [3, 5], [3, 5]])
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
