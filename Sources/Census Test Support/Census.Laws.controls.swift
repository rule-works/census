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
        public static func controls<Database: ISO.`9075`.`3`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: Swift.String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let made = Census.Controls.made
            var replay = made
            replay.replay = .init(
                repository: made.replay.repository,
                head: made.replay.head,
                run: made.replay.run,
                at: made.replay.at,
                resident: [100, 100, 100, 100, 100],
                running: 0
            )
            var lint = made
            lint.lint = made.lint.map { .init(repository: $0.repository, head: $0.head, tool: $0.tool, findings: 0, run: $0.run, at: $0.at) }
            var conformances = made
            conformances.verdicts = made.answers.map { answer in
                .init(
                    report: .conformance,
                    key: Census.Verdict.key(conformance: answer, of: made.conformances.repository),
                    judgement: .refused,
                    who: nil,
                    reason: "invented"
                )
            }
            let passing: [(Census.Check.Kind, Census.Controls)] = [(.replay, replay), (.lint, lint), (.conformances, conformances)]
            expect("every check census decides has a case", passing.map(\.0.rawValue).sorted(), Census.Controls.kinds.map(\.rawValue).sorted())
            for (kind, broken) in passing {
                expect("the made-up package of \(kind) fails for its stated reason", made.fails(kind), true)
                expect("a made-up package of \(kind) made to pass is refused", broken.fails(kind), false)
            }

            var cycle = made
            cycle.graph = .init(nodes: made.graph.nodes, edges: [], candidates: [], uses: Swift.Array(made.graph.uses.prefix(1)))
            var linked = made
            linked.resolved =
                made.resolved + [
                    .init(
                        package: made.resolved[0].package,
                        target: made.resolved[0].target,
                        from: ["First"],
                        position: .stored,
                        type: ["Second"],
                        declaring: .init(package: made.resolved[0].package, target: made.resolved[0].target)
                    )
                ]
            var copy = made
            copy.copies = Swift.Array(made.copies.prefix(1))
            let ruled: [(Census.Rule, Census.Controls)] = [(.packageCycle, cycle), (.unlinkedParts, linked), (.bodyCopy, copy)]
            expect("every rule that decides readiness has a case", ruled.map(\.0.rawValue).sorted(), Census.Controls.rules.map(\.rawValue).sorted())
            for (rule, broken) in ruled {
                expect("the made-up package of \(rule) fails for its stated reason", made.fails(rule), true)
                expect("a made-up package of \(rule) made to pass is refused", broken.fails(rule), false)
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
            func at(_ seconds: Swift.Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }

            let counts = Census.Lint.Tool.allCases.map { tool in (repository, head, tool, Cardinal.zero) }
            _ = try await store.record(.invented(.linux, at: 100, checks: [], lint: counts))
            func missing(_ controls: Census.Controls) async throws(ISO.`9075`.`3`.Error) -> [Swift.String] {
                _ = try await store.standings(at: at(200), controls: controls)
                return (try await store.readiness(of: [repository]).first?.missing ?? ["no answer"]).filter { $0.hasPrefix("lint") }
            }
            expect(
                "no package is ready on lint results whose case passes",
                try await missing(lint),
                Census.Lint.Tool.allCases.map { "lint: \($0) not measured" }
            )
            expect("lint results count while the case fails", try await missing(made), [])
            for (rule, broken) in ruled {
                func unmeasured(_ controls: Census.Controls) async throws(ISO.`9075`.`3`.Error) -> [Swift.String] {
                    _ = try await store.standings(at: at(200), controls: controls)
                    return (try await store.readiness(of: [repository]).first?.missing ?? ["no answer"]).filter { $0.hasPrefix("\(rule)") }
                }
                expect(
                    "no package is ready on \(rule) when its case passes",
                    try await unmeasured(broken),
                    ["\(rule): \(Census.Controls.unmeasured)"]
                )
                expect("\(rule) counts while its case fails", try await unmeasured(made), [])
            }
            let linted = try await store.checks(repository: repository, kind: .lint, controls: lint)
            expect("a lint check whose case passes is not measured", linted.map(\.state), [.notrun])
            expect("and says why", linted.map(\.detail), [Census.Controls.unmeasured])
            expect("the made-up package is in no answer", try await store.checks().filter { $0.repository == made.replay.repository }.count, 0)

            let replayed = Census.Replay(
                repository: "controlled/replayed",
                head: .invented(0x801),
                run: "https://invented.example/controls/replay",
                at: at(400),
                resident: [100, 100, 100, 100, 100],
                running: 0
            )
            expect("a replay whose case passes is not measured", try await store.record(replayed, controls: replay).state, .notrun)
            expect("a replay counts while the case fails", try await store.record(replayed, controls: made).state, .green)

            let open = made.conformances
            let answered = open.judged(by: made.answers, at: open.head, refusing: conformances.verdicts)
            expect("a refusal passes while the case fails", answered.outcome.isPassing, true)
            let distrusted = open.judged(by: made.answers, at: open.head, refusing: conformances.verdicts, controls: conformances)
            expect("a refusal does not count when the case passes", distrusted.outcome, .notMeasured)
            return violations
        }
    }
#endif
