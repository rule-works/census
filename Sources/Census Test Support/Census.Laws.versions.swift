#if Store && Rules
    import Cardinal
    import Census
    import Census_Store
    import Git
    import GitHub_API
    import ISO_9075_3
    import Sweep
    import Tagged
    import Time

    extension Census.Laws {
        static func versions<Database: ISO.`9075`.`3`.Database>(on store: Census.Store<Database>) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let fork: Census.Repository.ID = "stack-forks/owner-number"
            let (first, second, wrong) = (Git.Object.ID.invented(801), Git.Object.ID.invented(802), Git.Object.ID.invented(803))
            let (older, newer) = (Git.Object.ID.invented(811), Git.Object.ID.invented(812))
            func at(_ seconds: Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }
            func state(_ statement: Census.Repository.Statement) async throws(ISO.`9075`.`3`.Error) {
                guard let slug = GitHub.API.Repository.Slug(fork.underlying) else { return }
                _ = try await store.state([(slug, .init(stating: statement))], placing: [.init(repository: slug, visibility: .public, archived: false)], at: at(1))
            }
            func record(_ head: Git.Object.ID, tests: Cardinal, failing names: [String], at seconds: Int64) async throws(ISO.`9075`.`3`.Error) {
                let run = "https://invented.example/versions/\(seconds)"
                let result = Census.Result(
                    repository: fork,
                    head: head,
                    kind: .linux,
                    state: names.isEmpty ? .green : .red,
                    detail: "invented",
                    tests: tests,
                    unpassed: names.map { .init(test: $0, outcome: .failed) },
                    run: run,
                    at: at(seconds)
                )
                _ = try await store.record(Census.Sweep(kind: .linux, run: run, at: at(seconds), results: [result], lint: [], gates: []))
            }
            func speed(_ head: Git.Object.ID, beside baseline: Git.Object.ID, _ before: Cardinal, _ after: Cardinal, at seconds: Int64) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
                try await store.record(
                    Census.Speed(
                        repository: fork,
                        head: head,
                        baseline: baseline,
                        platform: .linux,
                        load: .tests,
                        run: "https://invented.example/versions/speed/\(seconds)",
                        at: at(seconds),
                        amounts: [.init(suite: "Number", metric: .allocations, before: before, after: after)]
                    )
                )
            }
            func shown(_ comparison: Census.Comparison?) -> [String] {
                guard let comparison else { return [] }
                func text(_ value: Cardinal?) -> String { value.map { "\(Int(clamping: $0))" } ?? "-" }
                let builds = comparison.builds.map { build in
                    "\(text(build.before?.tests)) \((build.before?.unpassed ?? []).map(\.test)) \(text(build.after?.tests))"
                }
                let rows = comparison.measures.filter { $0.metric == .allocations }.map { row in
                    "\(text(row.before)) \(text(row.after)) \(row.factor.map { "\($0)" } ?? "-") \(row.reached.map { "\($0)" } ?? "-")"
                }
                return [comparison.version ?? "-", comparison.baseline.description] + builds + rows
            }

            try await state(.init(class: .fork, matches: "6.0.1", baselines: [.init(version: "6.0.1", commit: first)]))
            try await record(first, tests: 10, failing: ["Number/testOld"], at: 1_000)
            try await record(older, tests: 10, failing: [], at: 1_100)
            expect("a speed beside the baseline of the version matched is kept", try await speed(older, beside: first, 100, 110, at: 1_200), 1)
            let old = ["6.0.1", first.description, "10 [\"Number/testOld\"] 10", "100 110 ×1.10 ×1.10"]
            expect("the comparison is with the version matched", shown(try await store.comparison(repository: fork)), old)

            try await state(.init(matches: "6.1.0"))
            expect("a fork that matches a version with no baseline has no comparison", try await store.comparison(repository: fork), nil)
            expect("the earlier version is still compared when it is asked", shown(try await store.comparison(repository: fork, version: "6.0.1")).first, "6.0.1")
            try await state(.init(baselines: [.init(version: "6.1.0", commit: second)]))
            expect(
                "a baseline for a new version is added, and the earlier one stays",
                try await store.placements(repository: fork).map(\.statement.baselines),
                [[.init(version: "6.0.1", commit: first), .init(version: "6.1.0", commit: second)]]
            )
            let missing = try await store.originals().filter { $0.repository == fork }
                .map { "\($0.baseline == second ? "6.1.0" : "6.0.1") \($0.missing(at: at(1_500)).map(\.rawValue))" }
            expect("the original of each version is measured once, the version matched first", missing, ["6.1.0 [\"linux\", \"macos\"]", "6.0.1 [\"macos\"]"])

            try await record(second, tests: 12, failing: ["Number/testNew"], at: 2_000)
            try await record(newer, tests: 12, failing: [], at: 2_100)
            expect("a speed beside an earlier baseline is not kept", try await speed(newer, beside: first, 100, 130, at: 2_150), 0)
            expect("a speed beside the new baseline is kept", try await speed(newer, beside: second, 125, 130, at: 2_200), 1)
            let new = ["6.1.0", second.description, "12 [\"Number/testNew\"] 12", "125 130 ×1.04 ×1.04"]
            expect("the comparison uses the new version's list and measures, and none of the earlier one's", shown(try await store.comparison(repository: fork)), new)
            expect(
                "the earlier version's measures stay readable, without a factor against another version",
                shown(try await store.comparison(repository: fork, version: "6.0.1")),
                ["6.0.1", first.description, "10 [\"Number/testOld\"] 12", "100 130 - -"]
            )
            expect("a version without a baseline has no comparison", try await store.comparison(repository: fork, version: "5.0.0"), nil)

            try await record(first, tests: 11, failing: [], at: 3_000)
            expect("a later sweep of an earlier baseline is no check of the fork", shown(try await store.comparison(repository: fork)), new)
            expect("it is kept as that baseline", shown(try await store.comparison(repository: fork, version: "6.0.1")).dropFirst(2).first, "11 [] 12")
            try await state(.init(matches: "6.0.1"))
            expect("a fork that goes back matches the baseline of that version again", shown(try await store.comparison(repository: fork)).prefix(2), ["6.0.1", first.description])
            try await state(.init(baselines: [.init(version: "6.0.1", commit: wrong)]))
            expect("a version stated again has nothing of the commit before", shown(try await store.comparison(repository: fork)).dropFirst(2).first, "- [] 12")
            expect("the other version keeps its own", shown(try await store.comparison(repository: fork, version: "6.1.0")).dropFirst(2).first, "12 [\"Number/testNew\"] 12")
            return violations
        }
    }
#endif
