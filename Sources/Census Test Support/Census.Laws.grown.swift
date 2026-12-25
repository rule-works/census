#if Store && Rules
    import Cardinal
    import Census
    import Census_SQL
    import Census_Store
    import Git
    import GitHub_API
    import ISO_9075_3
    import SQL
    import Tagged
    import Time

    extension Census.Laws {
        static func grown<Database: ISO.`9075`.`3`.Database>(
            of store: Census.Store<Database>,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect(_ law: String, _ actual: [String], _ expected: [String]) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            func grow(
                _ repository: Census.Repository.ID,
                _ commit: UInt,
                at second: Int64,
                _ targets: [(String, Cardinal)],
                since parent: UInt? = nil,
                naming issues: [Census.Growth.Issue] = [],
                judged: Bool = true
            ) async throws(ISO.`9075`.`3`.Error) -> Census.Check {
                let own = Census.Growth.Commit(
                    id: .invented(commit),
                    parents: parent.map { [.invented($0)] } ?? [],
                    targets: Set(targets.map(\.0)),
                    issues: issues
                )
                let earlier = parent.map { [Census.Growth.Commit(id: .invented($0), parents: [], targets: ["Core"], issues: [])] } ?? []
                return try await store.record(
                    Census.Growth(
                        repository: repository,
                        head: .invented(commit),
                        run: "https://invented.example/growth/\(second)",
                        at: .init(secondsSinceUnixEpoch: 1_795_000_000 + second),
                        isJudged: judged,
                        allowance: 50,
                        targets: targets.map { .init(name: $0.0, lines: $0.1) },
                        commits: [own] + earlier
                    )
                )
            }
            func after(
                _ name: String,
                _ targets: [(String, Cardinal)],
                naming issues: [Census.Growth.Issue] = [],
                judged: Bool = true
            ) async throws(ISO.`9075`.`3`.Error) -> [String] {
                let repository = Census.Repository.ID("grown/\(name)")
                _ = try await grow(repository, 0x601, at: 0, [("Core", 100)])
                return [try await grow(repository, 0x602, at: 10, targets, since: 0x601, naming: issues, judged: judged).state.rawValue]
            }
            guard let number = Census.Exception.Issue("grown/issues#7") else { return violations }
            let first = try await grow("grown/first", 0x601, at: 0, [("Core", 100)])
            expect("growth without an earlier count is not measured", [first.state.rawValue, first.detail], ["notrun", "not measured: no earlier count is held"])
            expect("a growth of 50 lines is green", try await after("fifty", [("Core", 150)]), ["green"])
            expect("a growth of 51 lines is red", try await after("more", [("Core", 151)]), ["red"])
            expect("a growth that names an open issue is green", try await after("open", [("Core", 151)], naming: [.init(number, state: .open)]), ["green"])
            expect("a growth that names a closed issue is red", try await after("closed", [("Core", 151)], naming: [.init(number, state: .closed)]), ["red"])
            expect("a growth whose issue was not read passes", try await after("unread", [("Core", 151)], naming: [.init(number, state: nil)]), ["green"])
            expect("a new target is not judged", try await after("new", [("Core", 100), ("Added", 900)]), ["green"])
            expect("a renamed target is not judged", try await after("renamed", [("Renamed", 900)]), ["green"])
            expect("a growth where lint does not judge is a note", try await after("elsewhere", [("Core", 151)], judged: false), ["green"])

            let apart = try await grow("grown/fifty", 0x603, at: 20, [("Core", 900)], since: 0x601)
            expect("an earlier count that is not among the commits read is no measure", [apart.state.rawValue], ["notrun"])
            let again = try await grow("grown/more", 0x602, at: 30, [("Core", 151)], since: 0x601)
            expect("a head counted again is compared with the count before it", [again.state.rawValue], ["red"])
            let next = try await grow("grown/more", 0x604, at: 40, [("Core", 160)], since: 0x602)
            expect("a head is compared with the newest count before it", [next.state.rawValue], ["green"])
            let more: Census.Repository.ID = "grown/more"
            let kept = try await database.read { connection throws(ISO.`9075`.`3`.Error) -> [String] in
                try Census.Growth.Target.Record.all.of(more).order(by: \.head).select { $0.head }.fetch.all(connection, maximum: Census.Bound.run)
            }
            expect("only the newest two heads are held", kept.map { String($0.suffix(3)) }, ["602", "604"])
            let checks = try await store.checks(repository: more, kind: .growth)
            expect("the check of growth stands beside the other checks", checks.map { "\($0.head.description.suffix(3)) \($0.state)" }, ["604 green"])
            return violations
        }
    }
#endif
