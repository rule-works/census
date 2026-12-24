#if Store && Rules
    import Cardinal
    public import Census
    import Census_Store
    import Git
    import GitHub_API
    public import ISO_9075_Call_Level_Interface
    import Tagged
    import Time

    extension Census.Laws {
        public static func evidence<Database: ISO.`9075`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.Error) -> [Violation] {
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
            let head = Git.Object.ID.invented(1)
            func at(_ seconds: Swift.Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }
            func result(
                _ name: Swift.String,
                _ state: Census.Check.State,
                tests: Cardinal? = nil,
                passed: Cardinal? = nil,
                untested: Swift.String? = nil,
                detail: Swift.String = ""
            ) -> Census.Result {
                .init(
                    repository: .init("stack/\(name)"),
                    head: head,
                    kind: .linux,
                    state: state,
                    detail: detail,
                    tests: tests,
                    passed: passed,
                    untested: untested,
                    run: "https://invented.example/evidence/1",
                    at: at(1_000)
                )
            }
            let cases: [(result: Census.Result, outcome: Census.Check.Outcome)] = [
                (result("passed", .green, tests: 3, passed: 3), .passed),
                (result("partly", .green, tests: 3, passed: 2), .notMeasured),
                (result("builds", .green, untested: "its manifest declares no test target"), .buildsOnly),
                (result("blank", .green, untested: ""), .notMeasured),
                (result("elsewhere", .offplatform, detail: "apple"), .doesNotApply),
                (result("unreached", .notrun, detail: "apple"), .notMeasured),
                (result("broken", .red, tests: 3), .failed),
                (result("blocked", .notbuilt, detail: "a dependency does not compile"), .notMeasured),
                (result("counted", .green, tests: 0, passed: 0), .notMeasured),
                (result("old", .green, detail: "its tests pass"), .notMeasured),
            ]
            _ = try await store.record(
                .init(kind: .linux, run: "https://invented.example/evidence/1", at: at(1_000), results: cases.map(\.result), lint: [])
            )
            for (written, outcome) in cases {
                let name = written.repository
                expect("\(name): the result says which of the five it is", try await store.results(repository: name).map(\.outcome), [outcome])
                expect("\(name): the check says the same", try await store.checks(repository: name, kind: .linux).map(\.outcome), [outcome])
            }
            expect(
                "what a result proves is read back as it was sent",
                try await store.results(repository: "stack/passed").map { [$0.tests, $0.passed] },
                [[3, 3]]
            )
            expect(
                "the reason a package only builds is read back",
                try await store.results(repository: "stack/builds").map(\.untested),
                ["its manifest declares no test target"]
            )
            expect(
                "a check that does not apply names its ground",
                try await store.checks(repository: "stack/elsewhere", kind: .linux).map(\.ground),
                [.init(cause: .platform, name: "apple")]
            )
            expect("a sweep counts as green only what proves something", try await store.sweeps().map(\.green), [2])
            expect("a day counts a proven green", try await store.days(repository: "stack/passed").map(\.green), [1])
            expect("a day counts a build with its reason", try await store.days(repository: "stack/builds").map(\.green), [1])
            expect("a day counts no green without evidence", try await store.days(repository: "stack/old").map(\.green), [0])
            expect("a day counts no green with a failing test", try await store.days(repository: "stack/partly").map(\.green), [0])

            let later = Census.Result(
                repository: "stack/old",
                head: head,
                kind: .linux,
                state: .green,
                detail: "its tests pass",
                tests: 4,
                passed: 4,
                run: "https://invented.example/evidence/2",
                at: at(2_000)
            )
            _ = try await store.record(.init(kind: .linux, run: later.run, at: later.at, results: [later], lint: []))
            expect(
                "evidence that comes later takes the place of a green without any",
                try await store.checks(repository: "stack/old", kind: .linux).map(\.outcome),
                [.passed]
            )
            let refused = Census.Repository.ID("stack/refused")
            let answer = Census.Conformances.Answer(target: "Pair", type: "Pair", conformance: "Hashable", state: "missing", finding: "possible and missing")
            _ = try await store.record(
                .init(
                    kind: .linux,
                    run: "https://invented.example/evidence/3",
                    at: at(3_000),
                    results: [],
                    lint: [],
                    gates: [
                        .init(
                            repository: refused,
                            head: head,
                            kind: .conformances,
                            state: .red,
                            detail: "1 types: 1 possible and missing, 0 declared and inferred, 0 not asked",
                            run: "https://invented.example/evidence/3",
                            at: at(3_000)
                        )
                    ]
                )
            )
            _ = try await store.record(
                Census.Conformances(
                    repository: refused,
                    head: head,
                    platform: "linux",
                    run: "https://invented.example/evidence/3",
                    at: at(3_000),
                    state: .red,
                    types: 1,
                    answers: [answer]
                )
            )
            expect("a finding without a reason fails", try await store.checks(repository: refused, kind: .conformances).map(\.outcome), [.failed])
            _ = try await store.judge(
                [
                    .init(
                        report: .conformance,
                        key: Census.Verdict.key(conformance: answer, of: refused),
                        judgement: .refused,
                        reason: "its order has no meaning"
                    )
                ],
                at: at(3_100)
            )
            expect("a refusal with its reason passes", try await store.checks(repository: refused, kind: .conformances).map(\.outcome), [.passed])
            return violations
        }
    }
#endif
