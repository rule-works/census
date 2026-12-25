#if Store && Rules
    import Cardinal
    public import Census
    import Census_Rules
    import Census_Store
    import Git
    import GitHub_API
    public import ISO_9075_Call_Level_Interface
    import Tagged
    import Time

    extension Census.Laws {
        public static func speed<Database: ISO.`9075`.Database>(on database: Database) async throws(ISO.`9075`.Error) -> [Violation] {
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
            let baseline = Git.Object.ID.invented(601)
            let fork: Census.Repository.ID = "stack/fork"
            let other: Census.Repository.ID = "stack/other-fork"
            func at(_ seconds: Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }
            for repository in [fork, other] {
                guard let slug = GitHub.API.Repository.Slug(repository.underlying) else { continue }
                _ = try await store.state(
                    [(slug, .init(stating: .init(class: .fork, baselines: [.init(commit: baseline)])))],
                    placing: [.init(repository: slug, visibility: .public, archived: false)],
                    at: at(1)
                )
            }
            func speed(
                _ repository: Census.Repository.ID,
                at seconds: Int64,
                head: UInt,
                on platform: Census.Check.Kind = .linux,
                load: Census.Measure.Load = .tests,
                from first: Git.Object.ID? = nil,
                _ amounts: [(String, Census.Measure.Metric, Cardinal, Cardinal)]
            ) -> Census.Speed {
                .init(
                    repository: repository,
                    head: .invented(head),
                    baseline: first ?? baseline,
                    platform: platform,
                    load: load,
                    run: "https://invented.example/speed/\(seconds)",
                    at: at(seconds),
                    amounts: amounts.map { .init(suite: $0.0, metric: $0.1, before: $0.2, after: $0.3) }
                )
            }
            func rows(_ repository: Census.Repository.ID) async throws(ISO.`9075`.Error) -> [String] {
                (try await store.comparison(repository: repository)?.measures ?? []).map { row in
                    let sides = [row.before, row.after].map { $0.map { "\(Int(clamping: $0))" } ?? "-" }
                    return "\(row.platform.map(\.rawValue) ?? "") \(row.metric) \(row.suite) \(sides[0]) \(sides[1]) \(row.factor.map { "\($0)" } ?? "-") "
                        + "\(row.reached.map { "\($0)" } ?? "-") \(row.load.map(\.rawValue) ?? "-")"
                }
            }
            func gaps(_ repository: Census.Repository.ID? = nil, hiding hidden: [String] = [], limit: Cardinal = 50) async throws(ISO.`9075`.Error) -> [String] {
                let held = try await Census.Rules(database).gaps(of: repository, hiding: hidden, limit: limit)
                return held.gaps.map { "\($0.repository.underlying) \($0.suite) \($0.factor) \(Int(clamping: $0.users))" } + ["\(Int(clamping: held.left)) left"]
            }

            let first = speed(fork, at: 1_000, head: 602, [("A", .allocations, 100, 300), ("A", .wall, 10, 90), ("B", .instructions, 0, 4), ("C", .allocations, 100, 104)])
            expect("a measurement is written, a row for each number", try await store.record(first), 4)
            expect(
                "each number stands on both sides with its factor, the factor reached and its load",
                try await rows(fork),
                [
                    "linux allocations A 100 300 ×3.00 ×3.00 tests", "linux allocations C 100 104 ×1.04 ×1.04 tests", "linux wall A 10 90 ×9.00 ×9.00 tests",
                    "linux instructions B 0 4 ×4.00 ×4.00 tests",
                ]
            )
            expect("the count that is far above the original's is a gap; time, and a count near it, are none", try await gaps(), ["stack/fork B ×4.00 0", "stack/fork A ×3.00 0", "0 left"])

            _ = try await store.record(speed(fork, at: 2_000, head: 603, [("A", .allocations, 100, 150)]))
            _ = try await store.record(speed(fork, at: 3_000, head: 604, [("A", .allocations, 100, 200)]))
            expect(
                "a worse ratio leaves the lowest one that was reached, and a number not measured again is gone",
                try await rows(fork),
                ["linux allocations A 100 200 ×2.00 ×1.50 tests"]
            )
            expect("an earlier measurement writes nothing", try await store.record(speed(fork, at: 2_500, head: 603, [("A", .allocations, 1, 1)])), 0)
            expect(
                "a measurement against another commit than the stated baseline writes nothing",
                try await store.record(speed(fork, at: 9_000, head: 605, from: .invented(9), [("A", .allocations, 1, 1)])),
                0
            )
            _ = try await store.record(speed(fork, at: 3_000, head: 604, on: .macos, [("A", .allocations, 10, 11)]))
            _ = try await store.record(speed(fork, at: 4_000, head: 604, load: .benchmarks, [("A", .allocations, 100, 400)]))
            expect(
                "each platform is held by itself, and another load reaches anew",
                try await rows(fork),
                ["linux allocations A 100 400 ×4.00 ×4.00 benchmarks", "macos allocations A 10 11 ×1.10 ×1.10 tests"]
            )

            let sweep = Census.Sweep(
                kind: .linux,
                run: "https://invented.example/sweep",
                at: at(5_000),
                results: [],
                lint: [],
                measures: [.init(repository: fork, head: .invented(604), platform: .linux, suite: "Fork", metric: .compile, value: 7, run: "https://invented.example/sweep", at: at(5_000))]
            )
            _ = try await store.record(sweep)
            expect("a sweep's measures leave those of the fork's own check", try await gaps(fork), ["stack/fork A ×4.00 0", "stack/fork A ×1.10 0", "0 left"])

            func taking(_ name: String, _ head: UInt, _ taken: [String]) -> Census.Revision.Facts {
                library(.composition, name, commit: .invented(head), dependencies: taken.map(slug), products: [.init(name)], targets: [.init(name)], types: [[.init(name)]])
            }
            _ = try await store.ingest(
                .init(
                    name: "users",
                    at: at(6_000),
                    revisions: [
                        taking("wide", 700, []), taking("narrow", 701, []), taking("one", 702, ["wide"]), taking("two", 703, ["wide"]), taking("three", 704, ["wide"]),
                        library(.fork, "fork", commit: .invented(604), dependencies: ["narrow"].map(slug), products: ["Fork"], targets: ["Fork"], types: [["Fork"]]),
                        library(.fork, "other-fork", commit: .invented(710), dependencies: ["narrow", "wide"].map(slug), products: ["Fork"], targets: ["Fork"], types: [["Fork"]]),
                    ]
                )
            )
            _ = try await store.record(speed(other, at: 1_000, head: 710, [("D", .allocations, 10, 15), ("E", .allocations, 10, 12)]))
            let ranked = ["stack/fork A ×4.00 2", "stack/other-fork D ×1.50 4", "stack/other-fork E ×1.20 4", "stack/fork A ×1.10 2"]
            expect("gaps are ranked by factor times the users of the package beneath that has most", try await gaps(), ranked + ["0 left"])
            expect("an answer is cut at its limit and counts what it left out", try await gaps(limit: 1), [ranked[0], "3 left"])
            expect("a hidden fork is in no answer", try await gaps(hiding: [fork.underlying]), Array(ranked[1...2]) + ["0 left"])
            expect("one fork's gaps are asked by its name", try await gaps("Stack/Other-Fork"), Array(ranked[1...2]) + ["0 left"])
            let beneath = try await Census.Rules(database).gaps(of: other).gaps.first?.beneath.map { "\($0.repository.underlying) \(Int(clamping: $0.users))" }
            expect("a gap names each package beneath its fork with its users", beneath, ["stack/wide 4", "stack/narrow 2"])

            if let slug = GitHub.API.Repository.Slug(fork.underlying) {
                _ = try await store.state([(slug, .init(stating: .init(baselines: [.init(commit: .invented(620))])))], at: at(7_000))
                expect("a baseline stated anew leaves no number measured beside the one before", try await gaps(fork), ["0 left"])
            }
            return violations
        }
    }
#endif
