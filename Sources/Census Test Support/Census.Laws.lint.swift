#if Store && Rules
    import Cardinal
    public import Census
    import Census_Store
    import Git
    public import ISO_9075_3
    import SQL
    import SQL_Migrations
    import Tagged
    import Time

    extension Census.Laws {
        public static func lint<Database: ISO.`9075`.`3`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: Swift.String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let store = Census.Store(database)
            do throws(SQL.Migrator<Database>.Error) {
                try await store.install()
            } catch {
                return [.init(law: "the schema installs", expected: "no error", actual: "\(error)")]
            }
            _ = try await store.ingest(Census.Run.Reading.sound)
            guard
                let (repository, read) = try await store.heads().min(by: { $0.key.underlying < $1.key.underlying }),
                let head = Git.Object.ID(rawValue: read)
            else {
                return [.init(law: "a sound reading holds a head", expected: "a head", actual: "none")]
            }
            func counted(_ at: Swift.Int64, _ counted: Git.Object.ID, swiftlint: Cardinal) async throws(ISO.`9075`.`3`.Error) {
                let counts = Census.Lint.Tool.allCases.map { tool in (repository, counted, tool, tool == .swiftlint ? swiftlint : Cardinal.zero) }
                _ = try await store.record(.invented(.linux, at: at, checks: [], lint: counts))
            }
            func ready() async throws(ISO.`9075`.`3`.Error) -> [Swift.String] {
                _ = try await store.standings(at: .init(secondsSinceUnixEpoch: 600))
                return (try await store.readiness(of: [repository]).first?.missing ?? ["no answer"]).filter { $0.hasPrefix("lint") }
            }
            func lint() async throws(ISO.`9075`.`3`.Error) -> [Census.Check.State] {
                try await store.checks(kind: .lint).filter { $0.repository == repository }.map(\.state)
            }

            try await counted(100, .invented(71), swiftlint: 2)
            try await counted(200, head, swiftlint: 1)
            expect("a repository never at zero has no lint check", try await lint(), [])
            expect("a repository never at zero names its findings, not red", try await ready(), ["lint: 1 findings (swiftlint 1)"])
            expect("a repository never at zero is not red", try await store.checks(state: .red).filter { $0.repository == repository }, [])

            try await counted(300, .invented(72), swiftlint: 0)
            try await counted(400, head, swiftlint: 0)
            expect("a repository at zero and clean is green on lint", try await lint(), [.green])
            expect("a repository at zero and clean misses no lint", try await ready(), [])

            try await counted(500, head, swiftlint: 2)
            expect("a finding after zero is red on lint", try await lint(), [.red])
            expect(
                "a red lint check names its findings",
                try await store.checks(repository: repository, kind: .lint, state: .red).map(\.detail),
                ["2 findings (swiftlint 2)"]
            )
            expect("readiness names a finding after zero as red", try await ready(), ["lint: red, 2 findings (swiftlint 2)"])
            return violations
        }
    }
#endif
