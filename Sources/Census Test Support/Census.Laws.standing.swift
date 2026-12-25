#if Store && Rules
    public import Census
    import Census_Store
    import Git
    public import ISO_9075_3
    import Sweep
    import Tagged
    import Time
    import Version
    import Package
    import Package_Manager_Model

    extension Census.Laws {
        public static func standing<Database: ISO.`9075`.`3`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: Swift.String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let store = Census.Store(database)
            do {
                try await store.install()
            } catch {
                return [.init(law: "the schema installs", expected: "no error", actual: "\(error)")]
            }
            func at(_ seconds: Swift.Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }
            let names = ["base", "middle", "top"]
            let beneath: [Swift.String: [Swift.String]] = ["base": [], "middle": ["base"], "top": ["base", "middle"]]
            let taken = ["middle": "base", "top": "middle"]
            func read(_ run: Swift.Int64, base: (head: Swift.UInt, content: Swift.String)) async throws(ISO.`9075`.`3`.Error) {
                let revisions = names.map { name -> Census.Revision.Facts in
                    let slug = "stack/\(name)"
                    var facts = Census.Revision.Facts(
                        revision: .init(
                            repository: .init(id: .init(slug), origin: nil, organization: "stack"),
                            commit: .invented(name == "base" ? base.head : 1)
                        ),
                        source: .init(
                            content: name == "base" ? base.content : "\(name)-1",
                            named: taken[name].map { ["stack/\($0)"] } ?? []
                        )
                    )
                    facts.packages = [.init(id: .init(slug), name: .init(name), tools: .init(major: 6, minor: 4, patch: 0))]
                    return facts
                }
                _ = try await store.ingest(.init(name: "run \(run)", at: at(run), revisions: revisions))
            }
            func measured(_ name: Swift.String, _ kind: Census.Check.Kind, _ state: Census.Check.State, at seconds: Swift.Int64, content: Swift.String? = nil) -> Census.Measured {
                let contents = ["base": "base-1", "middle": "middle-1", "top": "top-1"]
                let below = Swift.Dictionary(uniqueKeysWithValues: (beneath[name] ?? []).map { ($0, contents[$0] ?? "") })
                return .init(
                    repository: .init("stack/\(name)"),
                    head: .invented(1),
                    kind: kind,
                    measurement: .init(
                        content: content ?? contents[name] ?? "",
                        beneath: below,
                        outside: ["swiftlang/swift-syntax": "604"],
                        compiler: "swift 6.4",
                        machine: "image-1",
                        check: kind.rawValue
                    ),
                    state: state,
                    detail: "",
                    tests: 1,
                    passed: state == .green ? 1 : 0,
                    run: "https://invented.example/standing/\(seconds)",
                    at: at(seconds)
                )
            }
            func record(_ seconds: Swift.Int64, _ rows: [Census.Measured], lint: [Census.Lint] = []) async throws(ISO.`9075`.`3`.Error) {
                _ = try await store.record(
                    .init(
                        kind: .linux,
                        run: "https://invented.example/standing/\(seconds)",
                        at: at(seconds),
                        results: [],
                        lint: lint,
                        measured: rows
                    )
                )
            }
            func linted(_ head: Swift.UInt, of name: Swift.String, at seconds: Swift.Int64, findings: Swift.UInt = 0) -> [Census.Lint] {
                Census.Lint.Tool.allCases.map { tool in
                    .init(
                        repository: .init("stack/\(name)"),
                        head: .invented(head),
                        tool: tool,
                        measured: true,
                        findings: .init(findings),
                        notes: 0,
                        run: "https://invented.example/standing/lint",
                        at: at(seconds)
                    )
                }
            }
            func standings(_ seconds: Swift.Int64) async throws(ISO.`9075`.`3`.Error) -> [Swift.String: Census.Standing] {
                Swift.Dictionary(uniqueKeysWithValues: try await store.standings(at: at(seconds)).map { ($0.repository.underlying, $0) })
            }
            func states(_ found: [Swift.String: Census.Standing]) -> [Census.Standing.State?] { names.map { found["stack/\($0)"]?.state } }
            func ready(_ found: [Swift.String: Census.Standing]) -> [Swift.Bool?] { names.map { found["stack/\($0)"]?.isReady } }
            func below(_ found: [Swift.String: Census.Standing], _ name: Swift.String) -> [Swift.String]? {
                found["stack/\(name)"]?.beneath.map(\.underlying)
            }
            let gates = Census.Check.Kind.allCases.filter(\.isGate)

            try await read(100, base: (1, "base-1"))
            try await record(
                200,
                names.flatMap { name in gates.map { measured(name, $0, .green, at: 200) } },
                lint: names.flatMap { linted(1, of: $0, at: 200) }
            )
            var found = try await standings(300)
            expect("every package measured at its present inputs is ready", ready(found), [true, true, true])
            expect("a ready package was last ready now", found["stack/top"]?.readied, at(300))

            try await read(400, base: (2, "base-2"))
            found = try await standings(500)
            expect("a change at the bottom moves every package above it to rechecking", states(found), [.rechecking, .rechecking, .rechecking])
            expect("it waits for every gate", found["stack/top"]?.waiting.map(\.kind), gates.map(Census.Readiness.Reason.Kind.check))
            let answer = try await store.readiness(of: ["stack/top"]).first
            expect("the answer of a package above the change says rechecking", answer?.state, .rechecking)
            expect("the answer names what beneath it is not ready", answer?.beneath, ["stack/base", "stack/middle"])
            expect("the answer says when it was last ready", answer?.readied, at(300))
            expect("the packages beneath that are not ready are named", below(found, "top"), ["stack/base", "stack/middle"])
            expect("when it was last ready is kept", found["stack/top"]?.readied, at(300))

            try await read(600, base: (1, "base-1"))
            found = try await standings(700)
            expect("its return moves them back without a new run", ready(found), [true, true, true])

            try await record(800, [measured("middle", .linux, .red, at: 800)])
            try await record(750, [measured("middle", .linux, .green, at: 750)])
            found = try await standings(900)
            expect("a failure is not hidden by an older pass", states(found), [.ready, .notReady, .ready])
            expect("the failed check is named", found["stack/middle"]?.failed.map(\.kind), [.check(.linux)])
            expect("a package above a failed one is not ready", ready(found), [true, false, false])
            expect("the failed package is named beneath", below(found, "top"), ["stack/middle"])
            let above = try await store.readiness(of: ["stack/top"]).first
            expect("the answer of a package above a failed one is not ready", above?.state, .notReady)

            try await record(1_000, [measured("middle", .linux, .green, at: 1_000)])
            found = try await standings(1_100)
            expect("a later pass of the same inputs is ready again", ready(found), [true, true, true])

            try await record(1_200, [measured("middle", .linux, .red, at: 1_200, content: "middle-9")])
            found = try await standings(1_300)
            expect("a result of other inputs does not count", ready(found), [true, true, true])

            func causes(_ found: [Swift.String: Census.Standing], of kind: Census.Check.Kind) -> [[Census.Readiness.Cause]?] {
                names.map { found["stack/\($0)"]?.failed.first { $0.kind == .check(kind) }?.causes }
            }
            try await record(1_400, [measured("middle", .linux, .red, at: 1_400), measured("top", .linux, .red, at: 1_400)])
            found = try await standings(1_500)
            expect("a failed build above a ready package is own code", causes(found, of: .linux), [nil, [.code], [.beneath]])

            try await record(1_600, [measured("base", .linux, .red, at: 1_600)])
            found = try await standings(1_700)
            expect("a failed build beneath moves the same build of every package above it to code beneath", causes(found, of: .linux), [[.code], [.beneath], [.beneath]])
            let answers = try await store.readiness(of: ["stack/base", "stack/middle", "stack/top"])
            expect("no package counts as waiting for the cause of a failed check", [Census.Readiness.Wait](answers), [])

            try await record(1_800, [measured("base", .linux, .green, at: 1_800)])
            found = try await standings(1_900)
            expect("its repair moves them back without a new run", causes(found, of: .linux), [nil, [.code], [.beneath]])
            try await record(2_000, [measured("middle", .linux, .green, at: 2_000)])
            found = try await standings(2_100)
            expect("the repair of the last failure beneath is own code again", causes(found, of: .linux), [nil, nil, [.code]])

            try await record(2_200, [], lint: linted(1, of: "base", at: 2_200, findings: 1) + linted(1, of: "middle", at: 2_200, findings: 1))
            found = try await standings(2_300)
            expect("a lint failure above a lint failure stays own code", causes(found, of: .lint), [[.code], [.code], nil])
            return violations
        }
    }
#endif
