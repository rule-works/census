#if Store && Rules
    import Cardinal
    public import Census
    import Census_Store
    import Git
    public import ISO_9075_Call_Level_Interface
    import SQL
    import SQL_Migrations
    import Tagged
    import Time

    extension Census.Laws {
        public static func sites<Database: ISO.`9075`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.Error) -> [Violation] {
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
            let alpha: Census.Repository.ID = "sites/alpha"
            let head = Git.Object.ID.invented(501)
            func record(_ seconds: Swift.Int64, _ found: [(rule: Swift.String, line: Cardinal)]?, findings: Cardinal) async throws(ISO.`9075`.Error) {
                _ = try await store.record(.sited(at: seconds, repository: alpha, head: head, found: found, findings: findings))
            }
            func lines(
                tool: Census.Lint.Tool? = nil,
                rule: Swift.String? = nil,
                limit: Cardinal = Census.Lint.Sites.bound,
                after: Cardinal = 0
            ) async throws(ISO.`9075`.Error) -> [Swift.String] {
                try await store.sites(repository: alpha, tool: tool, rule: rule, limit: limit, after: after).sites.map { "\($0.rule):\($0.line)" }
            }

            try await record(100, [("forwarder", 3), ("forwarder", 1), ("forwarder", 2)], findings: 3)
            let first = try await store.sites(repository: alpha)
            expect("a sweep's sites are read in order of rule and line", first.sites.map { "\($0.rule):\($0.line)" }, ["forwarder:1", "forwarder:2", "forwarder:3"])
            expect("the sites say the head they were measured at", first.head, head)
            expect("the sites say the time they were measured at", first.at.map { $0.seconds }, 100)
            expect("each rule asked counts its findings beside its sites kept", first.kept.map { "\($0.rule) \($0.findings) \($0.kept)" }, ["forwarder 3 3"])
            expect("every site fits in one answer", first.left, 0)

            try await record(200, [("forwarder", 5), ("forwarder", 6)], findings: 2)
            expect("a later sweep's sites replace the earlier ones", try await lines(), ["forwarder:5", "forwarder:6"])

            try await record(300, nil, findings: 4)
            expect("a lint result without sites keeps the sites stored", try await lines(), ["forwarder:5", "forwarder:6"])
            expect(
                "findings counted above the sites kept show in the answer",
                try await store.sites(repository: alpha).kept.map { "\($0.findings) \($0.kept)" },
                ["4 2"]
            )

            try await record(400, [], findings: 0)
            expect("a lint result with no sites clears them", try await lines(), [])

            try await record(500, [("forwarder", 1), ("forwarder", 2), ("forwarder", 3), ("forwarder", 4), ("forwarder", 5), ("raw concept", 1)], findings: 6)
            try await record(450, [("forwarder", 9)], findings: 1)
            expect("an earlier sweep replaces no later sites", try await lines().count, 6)
            expect("a rule asked gives that rule's sites only", try await lines(rule: "raw concept"), ["raw concept:1"])
            expect("a tool with no findings gives no sites", try await lines(tool: .swiftlint), [])
            let page = try await store.sites(repository: alpha, rule: "forwarder", limit: 2)
            expect("a limit bounds the answer", page.sites.map(\.line), [1, 2])
            expect("left counts the sites after the answer", page.left, 3)
            expect("after passes over the sites already read", try await lines(rule: "forwarder", limit: 2, after: 2), ["forwarder:3", "forwarder:4"])
            let last = try await store.sites(repository: alpha, rule: "forwarder", limit: 2, after: 4)
            expect("the last page leaves none", "\(last.sites.map(\.line)) \(last.left)", "[5] 0")
            expect("a limit above the most gives the most", Census.Query.Sites(repository: alpha, tool: nil, rule: nil, limit: 1_000, after: 0).limit, Census.Lint.Sites.most)
            expect("a repository without sites gives none", try await store.sites(repository: "sites/beta").sites, [])
            return violations
        }
    }
#endif
