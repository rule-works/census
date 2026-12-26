#if Store && Rules
    import Cardinal
    public import Census
    import Census_Rules
    import Census_SQL
    import Census_Schema
    import Census_Store
    public import ISO_9075_3
    import SQL
    import SQL_Migrations
    import Tagged
    import Time

    extension Census.Laws {
        /// A finding is held once, whatever the number of runs that have it: the answers of a store that migrates to
        /// that form stay the same.
        public static func found<Database: ISO.`9075`.`3`.Database>(migrating database: Database) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            let migrator = Census_Schema::Census_Schema.migrator(for: Database.self)
            do throws(SQL.Migrator<Database>.Error) {
                try await migrator.migrate(database, before: "Census 81")
            } catch {
                return [.init(law: "the schema before the findings are held once installs", expected: "no error", actual: "\(error)")]
            }
            for statement in Self.findings { _ = try await database.execute(statement) }
            let before = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try connection.fetchAll(
                    """
                    SELECT "run" || '|' || "rule" || '|' || "package" || '|' || "detail" || '|' || coalesce("remedy", '-') || '|' || coalesce("remedyNamed", '-')
                    FROM "runFindings"
                    """
                ) { row throws(ISO.`9075`.`3`.Error) -> String in
                    guard case .text(let text) = try row.value(at: 0) else { throw .decoding("a finding is no text") }
                    return text
                }
            }
            do throws(SQL.Migrator<Database>.Error) {
                try await migrator.migrate(database)
            } catch {
                return [.init(law: "a store with findings migrates", expected: "no error", actual: "\(error)")]
            }

            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let (after, asked, held) = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                var after: [String] = []
                for run in 1...2 {
                    for finding in try Census.Query.Stored(of: Census.Rule.allCases, in: .init(run)).run(connection) {
                        let remedy = [finding.remedy?.kind.rawValue ?? "-", finding.remedy?.named ?? "-"]
                        after.append((["\(run)", finding.rule.rawValue, finding.package.underlying, finding.detail] + remedy).joined(separator: "|"))
                    }
                }
                return (
                    after,
                    try Census.Finding.Stored.of(1, rules: [.duplicatePath]).fetch.all(connection).count,
                    try Census.Finding.Stored.fetch.count(connection)
                )
            }
            expect("a run keeps each of its findings, as often as it names it", after.sorted(), before.sorted())
            expect("a run is asked for the findings of one rule", asked, 3)
            expect("two findings that differ in their remedy alone stay two", held, 5)
            return violations + (try await unfound(in: database, after: "the migration"))
        }

        static var findings: [ISO.`9075`.`2`.Fragment] {
            [
                #"INSERT INTO "runs" ("id", "name", "at") VALUES (1, 'one', CURRENT_TIMESTAMP), (2, 'two', CURRENT_TIMESTAMP)"#,
                """
                INSERT INTO "runFindings" ("run", "rule", "package", "detail", "remedy", "remedyNamed") VALUES
                (1, 'duplicate path', 'stack/beta', 'Alpha.Beta', NULL, NULL), (1, 'duplicate path', 'stack/beta', 'Alpha.Beta', NULL, NULL),
                (1, 'duplicate path', 'stack/alpha', 'Alpha.Beta', NULL, NULL), (1, 'body copy', 'stack/alpha', 'one', 'call', 'x()'),
                (2, 'duplicate path', 'stack/beta', 'Alpha.Beta', NULL, NULL), (2, 'body copy', 'stack/alpha', 'one', 'call', 'y()'), (2, 'body copy', 'stack/alpha', 'one', NULL, NULL)
                """,
            ]
        }

        /// Where a run goes, the findings that only it had go with it.
        public static func found<Database: ISO.`9075`.`3`.Database>(pruning database: Database) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            func rows() async throws(ISO.`9075`.`3`.Error) -> (held: Cardinal, found: Cardinal) {
                try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    (try Census.Finding.Stored.fetch.count(connection), try Census.Finding.Found.fetch.count(connection))
                }
            }
            let (store, rules) = (Census.Store(database), Census.Rules(database))
            let unsound = Census.Run.Reading.unsound
            let first = try await store.ingest(unsound)
            let once = try await rows()
            expect("a run has findings, and each is held once", once.held > 0 && once.held == once.found, true)
            let answer = try await rules.findings()
            _ = try await store.ingest(unsound)
            let twice = try await rows()
            expect("a second run with the same findings holds none of them again", twice.held, once.held)
            expect("a second run with the same findings has each of them", twice.found, once.found + once.found)
            expect("the second run answers as the first", try await rules.findings(), answer)
            violations += try await unfound(in: database, after: "a second run")

            let latest = try await store.newest()?.id ?? 0
            let finding = Census.Finding(rule: .duplicatePath, package: "stack/twice", detail: "Twice")
            let named = try await database.withRollback { connection throws(ISO.`9075`.`3`.Error) in
                try Census.Query.Finding([finding, finding], in: latest).run(connection)
                return try Census.Query.Stored(of: Census.Rule.listed, in: latest).run(connection)
            }
            expect("a run has the findings it was given last, one named twice twice", named, [finding, finding])

            var part = unsound
            part.revisions = Array(unsound.revisions.prefix(1))
            _ = try await store.ingest(part, joining: .latest)
            _ = try await store.ingest(Census.Run.Reading.recalled(at: unsound.at))
            expect("a run that was not derived goes when the next one comes", try await store.runs().contains { $0.id == latest }, false)
            violations += try await unfound(in: database, after: "a run that takes the place of one not derived")
            expect("an earlier run keeps its answer", try await rules.findings(in: first.run), answer)
            try await store.prune(keeping: 1)
            violations += try await unfound(in: database, after: "pruning")
            expect("pruning takes the findings that only an earlier run had", try await rows().held < once.held, true)
            return violations
        }

        static func unfound<Database: ISO.`9075`.`3`.Database>(in database: Database, after step: String) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            let (held, found) = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                (
                    try Census.Finding.Stored.where { stored in !Census.Finding.Found.where { $0.finding.eq(stored.id) }.exists() }.fetch.count(connection),
                    try Census.Finding.Found.where { found in !Census.Run.Record.where { $0.id.eq(found.run) }.exists() }.fetch.count(connection)
                )
            }
            if held == 0, found == 0 { return [] }
            return [.init(law: "after \(step) every finding held is one of a run held", expected: "0 and 0", actual: "\(held) and \(found)")]
        }
    }
#endif
