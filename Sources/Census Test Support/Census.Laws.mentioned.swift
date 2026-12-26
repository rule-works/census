#if Store && Rules
    import Cardinal
    public import Census
    import Census_SQL
    import Census_Schema
    public import ISO_9075_3
    import SQL
    import SQL_Migrations
    import Tagged

    extension Census.Laws {
        public static func mentioned<Database: ISO.`9075`.`3`.Database>(migrating database: Database) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            let migrator = Census_Schema::Census_Schema.migrator(for: Database.self)
            do throws(SQL.Migrator<Database>.Error) {
                try await migrator.migrate(database, before: "Census 82")
            } catch {
                return [.init(law: "the schema before a file is held once installs", expected: "no error", actual: "\(error)")]
            }
            _ = try await database.execute(
                """
                INSERT INTO "mentions" ("revision", "package", "target", "file", "name", "lines") VALUES
                (1, 'stack/alpha', 'Alpha', 'Sources/Alpha/One.swift', 'Beta', '1,4'), (1, 'stack/alpha', 'Alpha', 'Sources/Alpha/One.swift', 'Gamma', '2'),
                (1, 'stack/alpha', 'Other', 'Sources/Alpha/One.swift', 'Beta', '1'), (2, 'stack/alpha', 'Alpha', 'Sources/Alpha/One.swift', 'Beta', '3')
                """
            )
            do throws(SQL.Migrator<Database>.Error) {
                try await migrator.migrate(database)
            } catch {
                return [.init(law: "a store with mentions migrates", expected: "no error", actual: "\(error)")]
            }
            let (after, files) = try await database.read { connection throws(ISO.`9075`.`3`.Error) -> ([String], Cardinal) in
                var after: [String] = []
                for revision in 1...2 {
                    for (file, mention) in try Census.Mention.Record.of(revision).fetch.all(connection, maximum: 10) {
                        after.append(["\(file.revision)", file.package, file.target, file.file, mention.name, mention.lines].joined(separator: "|"))
                    }
                }
                return (after, try Census.Mention.File.fetch.count(connection))
            }
            let expected = [
                "1|stack/alpha|Alpha|Sources/Alpha/One.swift|Beta|1,4", "1|stack/alpha|Alpha|Sources/Alpha/One.swift|Gamma|2",
                "1|stack/alpha|Other|Sources/Alpha/One.swift|Beta|1", "2|stack/alpha|Alpha|Sources/Alpha/One.swift|Beta|3",
            ]
            var violations: [Violation] = []
            if after.sorted() != expected {
                violations.append(.init(law: "a revision keeps each of its mentions", expected: "\(expected)", actual: "\(after.sorted())"))
            }
            if files != 3 { violations.append(.init(law: "a file of a target of a revision is held once", expected: "3", actual: "\(files)")) }
            return violations
        }
    }
#endif
