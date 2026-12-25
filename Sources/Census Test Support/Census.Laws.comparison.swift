#if Store && Rules
    import Cardinal
    public import Census
    import Census_Store
    import Git
    import GitHub_API
    public import ISO_9075_3
    import Tagged
    import Time

    extension Census.Laws {
        public static func comparison<Database: ISO.`9075`.`3`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let store = Census.Store(database)
            do {
                try await store.install()
            } catch {
                return [.init(law: "the schema installs", expected: "no error", actual: "\(error)")]
            }
            violations += try await originals(on: store)
            violations += try await versions(on: store)
            let fork: Census.Repository.ID = "stack/fork"
            let other: Census.Repository.ID = "stack/other-fork"
            let before = Git.Object.ID.invented(501)
            let after = Git.Object.ID.invented(502)
            func at(_ seconds: Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }
            func sweep(
                _ repository: Census.Repository.ID,
                at seconds: Int64,
                head: Git.Object.ID,
                state: Census.Check.State = .green,
                tests: Cardinal,
                findings: Cardinal,
                calls: [(String, Cardinal)],
                switches: Cardinal,
                measures: [(String, Census.Measure.Metric, Cardinal)]
            ) -> Census.Sweep {
                let run = "https://invented.example/comparison/\(repository.underlying)/\(seconds)"
                let at = at(seconds)
                return .init(
                    kind: .linux,
                    run: run,
                    at: at,
                    results: [.init(repository: repository, head: head, kind: .linux, state: state, detail: "invented", tests: tests, run: run, at: at)],
                    lint: [.init(repository: repository, head: head, tool: .swiftLinter, findings: findings, run: run, at: at)],
                    gates: [
                        .init(repository: repository, head: head, kind: .allocations, state: .green, detail: "", run: run, at: at),
                        .init(repository: repository, head: head, kind: .hops, state: .green, detail: "", run: run, at: at),
                    ],
                    counts: calls.map { call, count in
                        .init(repository: repository, head: head, target: "Fork", call: call, count: count, expected: count, held: true, run: run, at: at)
                    },
                    hops: [
                        .init(repository: repository, head: head, functions: 9, switches: switches, spawns: 0, unknown: 0, neither: 1, run: run, at: at)
                    ],
                    measures: measures.map { suite, metric, value in
                        .init(repository: repository, head: head, platform: .linux, suite: suite, metric: metric, value: value, run: run, at: at)
                    }
                )
            }
            func text(_ value: Cardinal?) -> String { value.map { "\(Int(clamping: $0))" } ?? "-" }
            func rows(_ comparison: Census.Comparison?, _ metrics: [Census.Measure.Metric]) -> [String] {
                (comparison?.measures ?? []).filter { metrics.contains($0.metric) }.map { row in
                    "\(row.metric) \(row.suite) \(text(row.before)) \(text(row.after))"
                }
            }
            func builds(_ comparison: Census.Comparison?) -> [String] {
                (comparison?.builds ?? []).map { build in
                    "\(build.platform) \(build.before?.state.description ?? "-") \(text(build.before?.tests)) \(build.after?.state.description ?? "-") \(text(build.after?.tests))"
                }
            }
            func state(_ repository: Census.Repository.ID, _ statement: Census.Repository.Statement) async throws(ISO.`9075`.`3`.Error) {
                guard let slug = GitHub.API.Repository.Slug(repository.underlying) else { return }
                let stated = try await store.state(
                    [(slug, .init(stating: statement))],
                    placing: [.init(repository: slug, visibility: .public, archived: false)],
                    at: at(1)
                )
                if case .failure(let refusal) = stated { violations.append(.init(law: "a baseline is stated", expected: "stated", actual: "\(refusal)")) }
            }
            let timed: [Census.Measure.Metric] = [.wall, .score]
            let checked: [Census.Measure.Metric] = [.findings, .allocations, .switches]

            try await state(fork, .init(class: .fork))
            expect("a fork that states no baseline has no comparison", try await store.comparison(repository: fork), nil)
            try await state(fork, .init(baselines: [.init(commit: before)]))
            expect("a baseline is held beside what was stated", try await store.placements(repository: fork).map(\.statement), [.init(class: .fork, baselines: [.init(commit: before)])])
            expect(
                "a baseline nothing was measured at has an empty comparison",
                try await store.comparison(repository: fork),
                .init(repository: fork, baseline: before, baselines: [.init(commit: before)])
            )

            let first = sweep(
                fork,
                at: 1_000,
                head: before,
                tests: 7,
                findings: 5,
                calls: [("Fork.a()", 3), ("Fork.b()", 1)],
                switches: 4,
                measures: [("parse", .wall, 5_000_000_000), ("answers", .score, 800_000)]
            )
            _ = try await store.record(first)
            expect("a fork still at its baseline is checked there", try await store.checks(repository: fork, kind: .linux).map(\.head), [before])
            expect(
                "a fork measured at its baseline alone has nothing beside it",
                rows(try await store.comparison(repository: fork), checked),
                ["findings swift-linter 5 -", "allocations Fork: Fork.a() 3 -", "allocations Fork: Fork.b() 1 -", "switches  4 -"]
            )
            expect("its builds too stand on the side of the baseline alone", builds(try await store.comparison(repository: fork)), ["linux green 7 - -"])
            expect(
                "a fork has one comparison whatever capitals name it",
                try await store.comparison(repository: "Stack/Fork"),
                try await store.comparison(repository: fork)
            )

            _ = try await store.record(
                sweep(
                    fork,
                    at: 2_000,
                    head: after,
                    state: .red,
                    tests: 6,
                    findings: 0,
                    calls: [("Fork.a()", 0)],
                    switches: 1,
                    measures: [("parse", .wall, 2_000), ("print", .wall, 9), ("Fork", .compile, 700), ("Fork_Tests", .compile, 90)]
                )
            )
            func compiled() async throws(ISO.`9075`.`3`.Error) -> [String] {
                try await store.compiled(repository: fork).map { "\($0.platform?.rawValue ?? "") \($0.suite) \($0.value)" }
            }
            expect("the compile time of each module is held at the current head", try await compiled(), ["linux Fork 700", "linux Fork_Tests 90"])
            let compared = try await store.comparison(repository: fork)
            expect("the builds are compared by platform", builds(compared), ["linux green 7 red 6"])
            expect(
                "what a sweep measures at the current head stands beside the baseline",
                rows(compared, checked),
                ["findings swift-linter 5 0", "allocations Fork: Fork.a() 3 0", "allocations Fork: Fork.b() 1 -", "switches  4 1"]
            )
            expect("timed measures are compared by suite", rows(compared, timed), ["wall parse 5000000000 2000", "wall print - 9", "score answers 800000 -"])
            expect("a row names the head its current side was measured at", compared?.measures.first { $0.suite == "print" }?.head, after)

            let checks = try await store.checks(repository: fork)
            let allocations = try await store.allocations(repository: fork)
            let lint = try await store.lint(repository: fork)
            let results = try await store.results(repository: fork)
            _ = try await store.record(
                sweep(fork, at: 3_000, head: before, tests: 8, findings: 4, calls: [("Fork.a()", 2)], switches: 4, measures: [("parse", .wall, 6_000)])
            )
            expect("a later sweep of the baseline leaves the checks of the current head", try await store.checks(repository: fork), checks)
            expect("a later sweep of the baseline leaves the counts of the current head", try await store.allocations(repository: fork), allocations)
            expect("a later sweep of the baseline leaves the lint of the current head", try await store.lint(repository: fork), lint)
            expect("a later sweep of the baseline leaves the results of the current head", try await store.results(repository: fork), results)
            expect("a later sweep of the baseline leaves the compile times of the current head", try await compiled(), ["linux Fork 700", "linux Fork_Tests 90"])
            let again = try await store.comparison(repository: fork)
            expect("a later sweep of the baseline replaces what it measured again", builds(again), ["linux green 8 red 6"])
            expect(
                "what it measured again is one whole",
                rows(again, checked + timed),
                ["findings swift-linter 4 0", "allocations Fork: Fork.a() 2 0", "switches  4 1", "wall parse 6000 2000", "wall print - 9", "score answers 800000 -"]
            )
            _ = try await store.record(first)
            expect("an earlier sweep of the baseline leaves what is held", try await store.comparison(repository: fork), again)

            func reading(_ name: String, _ facts: [Census.Revision.Facts]) -> Census.Run.Reading { .init(name: name, at: at(4_000), revisions: facts) }
            func facts(_ head: Git.Object.ID, targets: Int, types: Int, dependencies: [GitHub.API.Repository.Slug]) -> Census.Revision.Facts {
                library(
                    .fork,
                    "fork",
                    commit: head,
                    dependencies: dependencies,
                    products: ["Fork"],
                    targets: (0..<targets).map { $0 == 0 ? "Fork" : .init("Fork \($0)") },
                    types: (0..<types).map { ["Fork", .init("T\($0)")] }
                )
            }
            try await state("stack/held", .init(class: .standard))
            _ = try await store.ingest(reading("current", [facts(after, targets: 1, types: 2, dependencies: [slug("held")])]))
            let outside: [GitHub.API.Repository.Slug] = [.init(owner: "outside", name: "one"), .init(owner: "outside", name: "two")]
            _ = try await store.ingest(carrying: reading("baseline", [facts(before, targets: 3, types: 5, dependencies: outside)]))
            expect("a reading of the baseline joins no run", try await store.heads()[fork], after.description)
            let structure: [Census.Measure.Metric] = [.files, .targets, .types, .dependencies]
            let expected = ["files  3 1", "targets  3 1", "types  5 2", "dependencies  2 0"]
            expect("the structure is compared", rows(try await store.comparison(repository: fork), structure), expected)
            expect("the comparison names the current head", try await store.comparison(repository: fork)?.head, after)
            try await store.prune(keeping: 1)
            expect("pruning keeps the reading of a baseline", rows(try await store.comparison(repository: fork), structure), expected)

            let ahead: Census.Repository.ID = "stack/ahead-fork"
            try await state(ahead, .init(class: .fork, baselines: [.init(commit: before)]))
            _ = try await store.ingest(
                reading("ahead", [library(.fork, "ahead-fork", commit: after, dependencies: [], products: ["Fork"], targets: ["Fork"], types: [["Fork"]])])
            )
            _ = try await store.record(sweep(ahead, at: 4_500, head: before, tests: 3, findings: 2, calls: [("Fork.a()", 2)], switches: 2, measures: []))
            expect("a sweep of the baseline is no check of a head that was read past it", try await store.checks(repository: ahead), [])
            expect("it stands as the baseline", builds(try await store.comparison(repository: ahead)), ["linux green 3 - -"])

            let whole = try await store.comparison(repository: fork)
            try await state(other, .init(class: .fork, baselines: [.init(commit: before)]))
            _ = try await store.record(sweep(other, at: 5_000, head: before, tests: 1, findings: 9, calls: [("Fork.a()", 9)], switches: 9, measures: [("parse", .wall, 9)]))
            _ = try await store.record(sweep(other, at: 6_000, head: after, tests: 1, findings: 9, calls: [("Fork.a()", 9)], switches: 9, measures: [("parse", .wall, 9)]))
            expect("another fork's measures are in no comparison but its own", try await store.comparison(repository: fork), whole)

            if let old = GitHub.API.Repository.Slug(fork.underlying), let new = GitHub.API.Repository.Slug("stack/renamed") {
                _ = try await store.state([(new, .init(.init(), naming: []))], renaming: [.init(of: old, to: new)], at: at(7_000))
                let renamed = try await store.comparison(repository: "stack/renamed")
                expect("a renamed fork keeps its baseline and what was measured at its head", builds(renamed), ["linux green 8 red 6"])
            }
            try await state(other, .init(baselines: [.init(commit: after)]))
            expect(
                "a baseline stated anew leaves nothing measured at the one before",
                rows(try await store.comparison(repository: other), timed),
                ["wall parse 9 -"]
            )
            return violations
        }
    }
#endif
