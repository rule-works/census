#if Store && Rules
    import Cardinal
    public import Census
    import Census_Rules
    import Census_Store
    import Git
    import GitHub_API
    public import ISO_9075_3
    import Package
    import Path
    import Tagged
    import Text
    public import Time

    extension Census.Laws {
        public enum Instance {}
    }

    extension Census.Laws.Instance {
        public static let now = Time.Instant(secondsSinceUnixEpoch: 1_795_900_000)
        public static let pair: Census.Repository.ID = "stack/pair"
        public static let couple: Census.Repository.ID = "stack/couple"
        public static let flame: Census.Repository.ID = "stack/flame"
        public static let lantern: Census.Repository.ID = "stack/lantern"
        public static let orchard: Census.Repository.ID = "acme/orchard"
        public static let hidden: Census.Repository.ID = "acme/hidden-ledger"

        static let head = Git.Object.ID.invented(0xf5)
        static let issue = Census.Exception.Issue("stack/couple#3")
        static let day: Int64 = 86_400
        static let start: Int64 = 1_795_000_000

        static func at(_ seconds: Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: start + seconds) }

        public static func fill<Database: ISO.`9075`.`3`.Database>(_ database: Database) async throws(ISO.`9075`.`3`.Error) {
            let store = Census.Store(database)
            for number in 1...5 as ClosedRange<Int64> {
                let earlier = [Self.pairs(.invented(0xf0 + UInt(number)))]
                _ = try await store.ingest(.init(name: "pair \(number)", at: at(number * 60), revisions: earlier))
            }
            _ = try await store.ingest(.init(name: "fleet", at: at(3_600), revisions: Self.fleet))
            _ = try await store.place(.init(owners: ["stack", "acme"], placements: Self.placements, at: at(3_700), complete: true))
            _ = try await store.derive()
            for sweep in Self.sweeps { _ = try await store.record(sweep) }
            for harness in Self.harnesses { _ = try await store.record(harness) }
            for repository in [Self.pair, Self.hidden] {
                _ = try await store.record(Self.interface(of: repository))
                _ = try await store.record(Self.coverage(of: repository))
                _ = try await store.record(Self.conformances(of: repository))
                _ = try await store.record(Self.unused(of: repository))
            }
            for testing in Self.testings { _ = try await store.record(testing) }
            for plan in Self.plans { try await Census.Sweep.Plan.record(plan, in: database) }
            if let issue = Self.issue { _ = try await store.issues([(issue, .open)], at: at(4_000)) }
            _ = try await store.judge(Self.verdicts, at: at(4_100))
            _ = try await store.standings(at: at(4_200))
        }
    }

    extension Census.Laws.Instance {
        static func facts(
            _ repository: Census.Repository.ID,
            _ class: Census.Repository.Class,
            _ target: Package::Package.Target.Name,
            takes: [Census.Repository.ID] = [],
            types: [Census.Declaration.Path] = []
        ) -> Census.Revision.Facts {
            let slug = Self.slug(repository)
            var facts = Census.Revision.Facts.invented(
                organization: slug.owner,
                name: slug.name,
                commit: Self.head,
                class: `class`,
                dependencies: takes.map(Self.slug),
                products: [.init(target.underlying)],
                targets: [target],
                types: types
            )
            facts.description = "\(target.underlying), invented."
            return facts
        }

        static func slug(_ repository: Census.Repository.ID) -> GitHub.API.Repository.Slug {
            let parts = repository.underlying.split(separator: "/").map(String.init)
            return .init(owner: .init(parts.first ?? ""), name: .init(parts.last ?? ""))
        }

        static func package(_ repository: Census.Repository.ID) -> Census.Package.ID { .init(repository.underlying) }

        static func holding(_ facts: Census.Revision.Facts, _ path: Census.Declaration.Path, _ fields: [(name: String, type: String)]) -> Census.Revision.Facts {
            var facts = facts
            guard let package = facts.packages.first?.id, let target = facts.targets.first?.name else { return facts }
            facts.members += fields.map { name, type in
                .init(package: package, target: target, owner: path, kind: .let, name: name, result: type, isStored: true, file: "Sources/A.swift")
            }
            return facts
        }

        static func pairs(_ commit: Git.Object.ID) -> Census.Revision.Facts {
            var facts = Self.holding(Self.facts(pair, .atom, "Pair", types: ["Pair"]), "Pair", [("first", "Int"), ("second", "String")])
            facts.locks = [
                .init(
                    package: Self.package(pair),
                    target: "Pair",
                    owner: "Pair",
                    name: "state",
                    type: "Mutex",
                    reason: "a synchronous callback reads it",
                    file: "Sources/Pair/Pair.swift",
                    line: 4
                ),
                .init(package: Self.package(pair), target: "Pair Tests", owner: "Probe", name: "seen", type: "NSLock", file: "Tests/Pair Tests/Probe.swift", line: 7),
            ]
            facts.members.append(
                .init(package: Self.package(pair), target: "Pair", owner: "Pair", name: "copied()", hasLogic: true, digest: "d9", file: "Sources/Pair/Pair.swift")
            )
            return .init(facts, at: commit)
        }

        static var fleet: [Census.Revision.Facts] {
            var couple = Self.holding(
                Self.facts(couple, .composition, "Couple", takes: [pair], types: ["Couple", "Couple.Side"]),
                "Couple",
                [("left", "Int"), ("right", "String")]
            )
            couple.parts = [
                .init(
                    package: Self.package(Self.couple),
                    target: "Couple",
                    parts: [.init(declarations: ["Couple"], users: ["Orchard"]), .init(declarations: ["Couple.Side"], users: [], isTraced: false)]
                )
            ]
            couple.members.append(
                .init(package: Self.package(Self.couple), target: "Couple", owner: "Couple", name: "copied()", hasLogic: true, digest: "d9", file: "Sources/Couple/Couple.swift")
            )
            couple.failures.append(.init(package: .init("stack/couple/Broken"), reason: "invented: the manifest does not evaluate"))
            let flame = Census.Revision.Facts.library("flame", targets: ["Flame", "Flame Kit"], gated: ["Flame Kit": ["Kit"]])
            let lamp = Census.Revision.Facts.consumer("lamp", takes: "Flame Kit", of: flame, asking: ["Kit", "Spare"], above: ["pair"])
            var orchard = Self.holding(
                Self.facts(orchard, .product, "Orchard", takes: [Self.couple, hidden], types: ["Orchard", "Orchard.Pair", "Pair"]),
                "Orchard.Pair",
                [("first", "Int"), ("second", "String")]
            )
            orchard.bodies = [
                .init(package: Self.package(Self.orchard), target: "Orchard", owner: "Orchard", member: "plain()"),
                .init(package: Self.package(Self.orchard), target: "Orchard", owner: "Orchard", member: "paired()", highest: Self.package(Self.pair)),
            ]
            var ledger = Self.holding(
                Self.facts(hidden, .product, "Hidden Ledger", takes: [Self.pair, Self.couple], types: ["Ledger", "Ledger.Pair", "Pair"]),
                "Ledger.Pair",
                [("first", "Int"), ("second", "String")]
            )
            ledger.bodies = [.init(package: Self.package(hidden), target: "Hidden Ledger", owner: "Ledger", member: "plain()")]
            ledger.locks = [.init(package: Self.package(hidden), target: "Hidden Ledger", owner: "Ledger", name: "shared", type: "Lock", file: "Sources/Ledger.swift")]
            return [
                Self.pairs(Self.head), couple, .init(flame, at: Self.head), .init(lamp, at: Self.head),
                Self.facts(lantern, .fork, "Lantern", types: ["Lantern"]), orchard, ledger,
            ]
        }

        static var placements: [Census.Placement] {
            func placed(_ repository: Census.Repository.ID, _ statement: Census.Repository.Statement, archived: Bool = false) -> Census.Placement {
                .init(repository: Self.slug(repository), visibility: repository == hidden ? .private : .public, archived: archived, statement: statement)
            }
            let exceptions = Self.issue.map { [Census.Exception(kind: .windows, issue: $0, who: "Ada", at: at(10))] } ?? []
            return [
                .init(
                    repository: Self.slug(pair),
                    visibility: .public,
                    archived: false,
                    description: "Two values as one.",
                    statement: .init(readme: "A", platforms: ["apple", "linux", "embedded"], embeddedTarget: "Pair", role: "pairs", former: ["stack/duo"]),
                    id: 101
                ),
                placed(couple, .init(clash: "Couple by another maker", platforms: ["apple", "linux"], organization: "stack", exceptions: exceptions)),
                placed(flame, .init(class: .standard, vendor: "Flame Inc.", layer: .system)),
                placed("stack/lamp", .init()),
                placed(
                    lantern,
                    .init(
                        class: .fork,
                        upstream: "https://github.com/elsewhere/lantern",
                        matches: "1.4.2",
                        baselines: [.init(version: "1.4.2", commit: .invented(0xb0))],
                        ci: "per-issue",
                        latest: "1.4.3",
                        proof: .init(tests: 12, passing: 11),
                        differences: ["Lantern.dim() throws."],
                        tagged: ["1.4.2 0000000000000000000000000000000000000001"]
                    )
                ),
                placed(orchard, .init(class: .product, governs: true)),
                placed(hidden, .init(class: .product)),
                placed("stack/ember", .init(), archived: true),
            ]
        }
    }

    extension Census.Laws.Instance {
        static func run(_ kind: Census.Check.Kind, _ seconds: Int64) -> String { "https://invented.example/runs/\(kind.rawValue)/\(seconds)" }

        static func sweep(
            _ kind: Census.Check.Kind,
            _ seconds: Int64,
            _ results: [(Census.Repository.ID, Census.Check.State, String)],
            partial: Bool = false
        ) -> Census.Sweep {
            let run = Self.run(kind, seconds)
            return .init(
                kind: kind,
                run: run,
                started: at(seconds - 600),
                at: at(seconds),
                partial: partial,
                rule: "0000000000000000000000000000000000000abc",
                swift: "Swift 6.4",
                image: "invented:1",
                jobs: [
                    .init(
                        name: "sweep / Part (one)",
                        part: "one",
                        tested: 2,
                        members: 3,
                        files: 40,
                        build: 50,
                        test: 6,
                        rounds: 1,
                        seconds: 60,
                        queued: at(seconds - 700),
                        started: at(seconds - 600),
                        completed: at(seconds - 100),
                        conclusion: "success"
                    ),
                    .init(name: "sweep / Part (two)", part: "two", conclusion: "cancelled"),
                ],
                results: results.map { repository, state, detail in
                    .init(
                        repository: repository,
                        head: Self.head,
                        kind: kind,
                        state: state,
                        reason: .init(state: state, detail: detail),
                        detail: detail,
                        tests: state == .green ? 9 : nil,
                        passed: state == .green ? 9 : nil,
                        testSeconds: state == .green ? 3 : nil,
                        seconds: 20,
                        run: run,
                        at: at(seconds)
                    )
                },
                lint: []
            )
        }

        static var sweeps: [Census.Sweep] {
            [
                Self.sweep(.linux, day, [(pair, .green, "its tests pass"), (couple, .green, "its tests pass"), (hidden, .green, "its tests pass")]),
                Self.sweep(.macos, day + 100, [(pair, .green, "its tests pass"), (couple, .red, "a test fails"), (hidden, .notrun, "its fetch failed")]),
                Self.sweep(.windows, day + 200, [(pair, .notbuilt, "it depends on couple, whose sources do not compile"), (couple, .excepted, "excepted"), (hidden, .red, "error: no")]),
                Self.sweep(.embedded, day + 300, [(pair, .green, ""), (couple, .offplatform, "it names it nowhere"), (hidden, .offplatform, "")]),
                Self.sweep(.linuxDefault, day + 400, [(pair, .empty, "no source without a trait"), (couple, .green, "")]),
                Self.release, Self.latest, Self.baseline,
            ]
        }

        static var release: Census.Sweep {
            let run = Self.run(.linuxRelease, day + 500)
            let at = at(day + 500)
            let both = [pair, hidden]
            func check(_ repository: Census.Repository.ID, _ kind: Census.Check.Kind, _ state: Census.Check.State, _ detail: String) -> Census.Check {
                .init(repository: repository, head: Self.head, kind: kind, state: state, detail: detail, run: run, at: at)
            }
            return .init(
                kind: .linuxRelease,
                run: run,
                at: at,
                results: both.map { .init(repository: $0, head: Self.head, kind: .linuxRelease, state: .green, detail: "", tests: 9, passed: 9, run: run, at: at) },
                lint: [],
                gates: both.flatMap { repository in
                    [
                        check(repository, .allocations, .red, "2 calls counted, 1 over"), check(repository, .validate, .green, ""), check(repository, .hops, .green, "4 of 10"),
                        check(repository, .hidden, .green, "2 of 10"), check(repository, .readme, .red, "README-GENERATED 1"),
                    ]
                },
                counts: both.flatMap { repository in
                    [("Pair.swap()", 0, true), ("Pair.map(_:)", 2, false)].map { call, count, held in
                        .init(repository: repository, head: Self.head, target: "Pair", call: call, count: count, expected: 0, held: held, run: run, at: at)
                    }
                },
                uncounted: both.map { .init(repository: $0, head: Self.head, target: "Pair", declaration: "Pair.folded(_:)", reason: "generic", run: run, at: at) },
                hops: both.map { .init(repository: $0, head: Self.head, functions: 10, switches: 4, spawns: 1, unknown: 2, neither: 3, run: run, at: at) },
                hidden: both.map {
                    .init(
                        repository: $0,
                        head: Self.head,
                        functions: 10,
                        hidden: 2,
                        unknown: 1,
                        clean: 7,
                        sources: .init(taskLocal: 1, global: 2, clock: 3, random: 4, environment: 5, files: 6, network: 7, processes: 8),
                        run: run,
                        at: at
                    )
                },
                entries: both.map {
                    .init(repository: $0, head: Self.head, function: "Pair.now()", sources: ["global", "clock"], lines: ["Sources/Pair/Pair.swift:4"], run: run, at: at)
                }
            )
        }

        static var latest: Census.Sweep {
            let run = Self.run(.linux, 2 * day)
            let at = at(2 * day)
            let both = [couple, hidden]
            func count(_ repository: Census.Repository.ID, _ rule: String, _ severity: Census.Lint.Severity, _ findings: Cardinal) -> Census.Lint.Count {
                .init(repository: repository, head: Self.head, tool: .swiftLinter, rule: rule, severity: severity, findings: findings, run: run, at: at)
            }
            return .init(
                kind: .linux,
                run: run,
                started: Self.at(2 * day - 900),
                at: at,
                partial: true,
                rule: "0000000000000000000000000000000000000abd",
                swift: "Swift 6.4",
                image: "invented:2",
                results: both.map {
                    .init(
                        repository: $0,
                        head: Self.head,
                        kind: .linux,
                        state: .red,
                        reason: .compile,
                        detail: "error: cannot find 'left' in scope",
                        seconds: 31,
                        run: run,
                        at: at
                    )
                },
                lint: ([pair] + both).flatMap { repository in
                    Census.Lint.Tool.allCases.map { tool in
                        .init(
                            repository: repository,
                            head: Self.head,
                            tool: tool,
                            measured: repository == pair || tool != .swiftlint,
                            findings: repository != pair && tool == .swiftLinter ? 3 : 0,
                            notes: repository != pair && tool == .swiftLinter ? 1 : 0,
                            run: run,
                            at: at
                        )
                    }
                },
                rules: both.flatMap { [count($0, "forwarder", .error, 2), count($0, "raw concept", .warning, 1), count($0, "general body", .note, 1)] },
                sites: both.flatMap { repository in
                    [("forwarder", Census.Lint.Severity.error, 4 as Cardinal), ("forwarder", .error, 9), ("raw concept", .warning, 12)].map { rule, severity, line in
                        .init(
                            repository: repository,
                            head: Self.head,
                            tool: .swiftLinter,
                            rule: rule,
                            severity: severity,
                            file: "Sources/Couple/Couple.swift",
                            line: line,
                            column: 5,
                            message: "\(rule) <here> & there",
                            run: run,
                            at: at
                        )
                    }
                },
                sited: both,
                loosenings: both.enumerated().map { index, repository in
                    .init(
                        repository: repository,
                        commit: .invented(0xc0 + UInt(index)),
                        file: "Tests/Couple Tests/Couple Tests.swift",
                        line: 8,
                        kind: "expectation",
                        test: "holds both",
                        named: index == 0,
                        run: run,
                        at: at
                    )
                }
            )
        }

        static var baseline: Census.Sweep {
            let run = Self.run(.macos, 3 * day)
            let at = at(3 * day)
            let heads: [(Git.Object.ID, Cardinal)] = [(.invented(0xb0), 9), (Self.head, 4)]
            return .init(
                kind: .macos,
                run: run,
                at: at,
                results: heads.map {
                    .init(repository: lantern, head: $0.0, kind: .macos, state: .green, detail: "its tests pass", tests: $0.1, passed: $0.1, testSeconds: $0.1, run: run, at: at)
                },
                lint: heads.map { .init(repository: lantern, head: $0.0, tool: .swiftLinter, findings: $0.1, run: run, at: at) },
                measures: heads.flatMap { head, value in
                    [("parse", Census.Measure.Metric.wall), ("answers", .score), ("", .files)].map { suite, metric in
                        .init(repository: lantern, head: head, platform: .macos, suite: suite, metric: metric, value: value, run: run, at: at)
                    }
                }
            )
        }
    }

    extension Census.Laws.Instance {
        static var harnesses: [Census.Harness] {
            ["fix", "rename"].enumerated().map { index, tool in
                let run = "https://invented.example/harness/\(tool)"
                let at = at(4 * day + Int64(index))
                return .init(
                    tool: tool,
                    run: run,
                    rule: "0000000000000000000000000000000000000abc",
                    at: at,
                    results: [couple, hidden].map {
                        .init(
                            repository: $0,
                            head: Self.head,
                            tool: tool,
                            verdict: index == 0 ? "kept" : "dropped",
                            reason: index == 0 ? "fewer findings" : "its tests fail",
                            before: 5,
                            after: index == 0 ? 2 : 5,
                            run: run,
                            at: at
                        )
                    }
                )
            }
        }

        static func interface(of repository: Census.Repository.ID) -> Census.Interface {
            .init(
                repository: repository,
                head: Self.head,
                platform: "linux",
                run: Self.run(.interface, day),
                at: at(day),
                symbols: [
                    .init(module: "Pair", kind: "struct", name: "Pair", declaration: "struct Pair<First, Second>", conformances: ["Swift.Sendable where First: Sendable", "Swift.Equatable"]),
                    .init(module: "Pair", kind: "method", name: "Pair.swapped()", declaration: "func swapped() -> Pair<Second, First>"),
                    .init(module: "Pair Kit", kind: "func", name: "paired(_:_:)", declaration: "func paired<A, B>(_ a: A, _ b: B) -> Pair<A, B>"),
                ]
            )
        }

        static func coverage(of repository: Census.Repository.ID) -> Census.Coverage {
            .init(
                repository: repository,
                head: Self.head,
                platform: "linux",
                run: Self.run(.coverage, day),
                at: at(day),
                state: .red,
                lines: .init(total: 10, executed: 7),
                passed: true,
                functions: [
                    .init(target: "Pair", name: "Pair.swapped()", file: "Sources/Pair/Pair.swift", line: 4, count: 0, state: .never),
                    .init(target: "Pair", name: "Pair.metal", state: .absent),
                    .init(target: "Pair", name: "Pair.map(_:)", file: "Sources/Pair/Pair.swift", line: 9, count: 2, state: .executed),
                ],
                generated: 3
            )
        }

        static func conformances(of repository: Census.Repository.ID) -> Census.Conformances {
            .init(
                repository: repository,
                head: Self.head,
                platform: "linux",
                run: Self.run(.conformances, day),
                at: at(day),
                state: .red,
                types: 1,
                answers: [
                    .init(target: "Pair", type: "Pair", conformance: "Sendable", state: "declared", frozen: true, generic: true, finding: "declared and inferred"),
                    .init(target: "Pair", type: "Pair", conformance: "Hashable", state: "missing", generic: true, message: "Second is not Hashable"),
                ]
            )
        }

        static func unused(of repository: Census.Repository.ID) -> Census.Unused {
            .init(
                repository: repository,
                head: Self.head,
                platform: "linux",
                run: Self.run(.interface, day + 1),
                at: at(day + 1),
                dependents: ["acme/orchard", "stack/couple"],
                symbols: [
                    .init(module: "Pair", name: "Pair", kind: "struct", word: "Pair", dependents: ["stack/couple"]),
                    .init(module: "Pair", name: "Pair.swapped()", kind: "method", word: "swapped"),
                ]
            )
        }

        static var testings: [Census.Testing] {
            func testing(_ repository: Census.Repository.ID, _ seconds: Int64, unmet: Cardinal, _ bodies: [Census.Testing.Body]) -> Census.Testing {
                .init(
                    repository: repository,
                    head: seconds == day ? Self.head : .invented(0xf6),
                    platform: "linux",
                    run: Self.run(.linux, seconds),
                    at: at(seconds),
                    counts: [.init(rule: .met, findings: unmet), .init(rule: .paired, findings: 1), .init(rule: .snapshot, findings: 0)],
                    bodies: bodies
                )
            }
            func body(_ name: String, _ line: Cardinal, _ digest: Census.Testing.Body.Digest) -> Census.Testing.Body {
                .init(name: name, file: "Tests/Invented Tests/Invented Tests.swift", line: line, digest: digest)
            }
            return [
                testing(pair, day, unmet: 2, [body("a pair swaps", 9, "a1"), body("a pair maps", 21, "a2")]),
                testing(couple, day, unmet: 3, []),
                testing(couple, day * 2, unmet: 1, [body("a couple swaps", 12, "a1"), body("a couple quarrels", 30, "c1")]),
                testing(hidden, day, unmet: 4, [body("a hidden entry", 5, "b1")]),
                testing(orchard, day, unmet: 0, [body("an orchard swaps", 7, "a1"), body("an orchard entry", 19, "b1")]),
            ]
        }

        static var plans: [Census.Sweep.Plan] {
            [
                .init(
                    kind: .linux,
                    run: "https://invented.example/runs/linux/next",
                    started: .init(secondsSinceUnixEpoch: Self.now.seconds - 3_600),
                    parts: [.init(id: "linux-1", repositories: [pair, hidden]), .init(id: "linux-2", repositories: [couple])]
                )
            ]
        }

        static var verdicts: [Census.Verdict] {
            let orchard = Self.package(orchard)
            return [
                .init(namesake: Self.orchard, path: "Orchard.Pair", judgement: .duplicate, job: 7, reason: "It is the atom's pair."),
                .init(shape: .struct, text: "Int, String", judgement: .different, reason: "A couple has sides."),
                .init(
                    finding: .init(rule: .generalBody, package: orchard, detail: "Orchard: Orchard.plain() names no type of a package"),
                    judgement: .moves,
                    job: 8,
                    destination: Self.package(hidden),
                    reason: "It belongs in the ledger."
                ),
                .init(report: .unlinkedParts, key: "stack/couple Couple", judgement: .exception, issue: Self.issue, who: "Ada", reason: "Until the split."),
                .init(report: .thinning, key: Census.Verdict.key(thinning: Self.orchard), judgement: .splits, job: 9, reason: "Two concepts."),
            ]
        }
    }
#endif
