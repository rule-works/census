#if Store
    import Cardinal
    import Census
    import Census_SQL
    import Census_Store
    import Git
    import ISO_9075_Call_Level_Interface
    import SQL
    import Tagged

    extension Census.Laws {
        static func expired<Database: ISO.`9075`.Database>(
            of store: Census.Store<Database>,
            on database: Database
        ) async throws(ISO.`9075`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let day: Int64 = 86_400
            let start: Int64 = 20_000 * day
            let tau: Census.Repository.ID = "stack/tau"
            let heads: [Git.Object.ID] = [.invented(401), .invented(402), .invented(403), .invented(404), .invented(405)]
            func counted(_ head: Git.Object.ID, _ findings: Cardinal) -> [(Census.Repository.ID, Git.Object.ID, Census.Lint.Tool, Cardinal)] {
                Census.Lint.Tool.allCases.map { (tau, head, $0, findings) }
            }
            _ = try await store.record(.invented(at: start, checks: [(tau, heads[0], .green)], lint: counted(heads[0], 0)))
            _ = try await store.record(.invented(at: start + day, checks: [(tau, heads[1], .green)], lint: counted(heads[1], 0)))
            _ = try await store.record(.invented(at: start + 2 * day, checks: [(tau, heads[2], .red)], lint: counted(heads[2], 2)))
            _ = try await store.record(.invented(at: start + 3 * day, checks: [(tau, heads[3], .notrun)], lint: counted(heads[3], 1)))
            let shown = (try await store.checks(repository: tau), try await store.lint(repository: tau, tool: nil))
            func held() async throws(ISO.`9075`.Error) -> (checks: [String], lint: [String]) {
                try await database.read { connection throws(ISO.`9075`.Error) -> (checks: [String], lint: [String]) in
                    let checks = try Census.Check.Record.of(heads: heads.map(\.description)).fetch.all(connection, maximum: Census.Bound.run).map(\.head)
                    let lint = try Census.Lint.Record.of(heads: heads.map(\.description)).fetch.all(connection, maximum: Census.Bound.run).map(\.head)
                    return (Set(checks).sorted(), Set(lint).sorted())
                }
            }
            func listed(_ indices: [Int]) -> [String] { indices.map { heads[$0].description }.sorted() }
            expect("a month keeps every check", try await held().checks, listed([0, 1, 2, 3]))
            expect("a month keeps every lint count", try await held().lint, listed([0, 1, 2, 3]))
            _ = try await store.record(.invented(at: start + 40 * day, checks: [("stack/upsilon", heads[4], .green)]))
            expect("beyond a month the newest check and the newest verdict are held", try await held().checks, listed([2, 3, 4]))
            expect("beyond a month the newest count and the newest clean head are held", try await held().lint, listed([1, 3]))
            expect("what expired changes no answer about the checks", try await store.checks(repository: tau), shown.0)
            expect("what expired changes no answer about the lint", try await store.lint(repository: tau, tool: nil), shown.1)
            return violations
        }
    }
#endif
