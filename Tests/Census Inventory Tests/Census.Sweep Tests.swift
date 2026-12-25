#if Inventory
    import Cardinal
    import Census
    import Census_Inventory
    import Git
    import GitHub_API
    import JSON
    import Sweep
    import Tagged
    import Testing
    import Time

    @Suite(.timeLimit(.minutes(1))) struct `Census.Sweep Tests` {
        static func id(_ digit: String) -> Git.Object.ID {
            Git.Object.ID(rawValue: String(repeating: "0", count: 40 - digit.count) + digit)!
        }

        static func header(
            platform: String = "linux",
            run: String = "https://invented.example/runs/7",
            started: String = "2026-01-02T03:00:00Z",
            finished: String = "2026-01-02T04:05:06Z",
            partial: Bool = false,
            scope: String = "whole",
            rule: String = "",
            swift: String = "",
            image: String = "",
            jobs: [Sweep::Sweep.Job] = [],
            parts: [Sweep::Sweep.Part] = []
        ) -> Sweep::Sweep.Header {
            .init(
                platform: platform,
                run: run,
                started: started,
                finished: finished,
                partial: partial,
                scope: scope,
                tested: [],
                rule: rule,
                swift: swift,
                image: image,
                jobs: jobs,
                counts: [:],
                heads: [:],
                parts: parts
            )
        }

        static func check(_ name: String, _ digit: String, _ state: Sweep::Sweep.State, _ detail: String = "") -> Sweep::Sweep.Check {
            .init(name: name, owner: "stack", sha: id(digit), state: state, detail: detail)
        }

        static func result(
            _ name: String,
            _ digit: String,
            _ state: Sweep::Sweep.State,
            _ detail: String = "",
            owner: String = "stack",
            tests: Cardinal? = nil,
            testing: Cardinal? = nil
        ) -> Sweep::Sweep.Result {
            .init(name: name, owner: owner, sha: id(digit), state: state, detail: detail, part: "linux-1", tests: tests, testing: testing)
        }

        static func lint(
            _ name: String,
            _ digit: String,
            findings: [String: Cardinal],
            notes: [String: Cardinal] = [:],
            rules: [Sweep::Sweep.Lint.Count] = [],
            unmeasured: [String] = [],
            sites: [Sweep::Sweep.Lint.Site]? = nil
        ) -> Sweep::Sweep.Lint {
            .read(
                .init(
                    name: name,
                    owner: "stack",
                    sha: id(digit),
                    measured: unmeasured.isEmpty,
                    source: 0,
                    findings: findings,
                    notes: notes,
                    rules: rules,
                    tools: unmeasured,
                    unmeasured: Cardinal(UInt(unmeasured.count)),
                    reason: "",
                    package: 0,
                    first: "",
                    seconds: 1,
                    sites: sites
                )
            )
        }

        static let record = Sweep::Sweep.Record(
            header: header(),
            results: [
                result("alpha", "a", .green, "its tests pass", tests: 2),
                result("beta", "b", .red, "its tests fail"),
                result("gamma", "c", .excepted, "not on linux"),
                result("delta", "d", .notrun, "not reached"),
                result("zeta", "10", .notbuilt, "not built"),
                .init(name: "epsilon", owner: "stack", state: .notrun, detail: "its part ended without a result", part: "linux-1"),
            ],
            lint: [
                lint("alpha", "a", findings: ["swift-format": 2, "swift-linter": 5, "swiftlint": 0]),
                .left(.init(name: "beta", owner: "stack", sha: id("b"), detail: "not fetched")),
            ]
        )

        static func parsed(_ record: Sweep::Sweep.Record) throws(Census.Inventory.Error) -> Census.Sweep {
            try parsed(record.json.serialize())
        }

        static func parsed(_ text: String) throws(Census.Inventory.Error) -> Census.Sweep {
            try Census.Sweep(parsing: Array(text.utf8), organization: "stack")
        }

        @Test func `a record holds its checks and its measured lint counts`() throws {
            let sweep = try Self.parsed(Self.record)
            let at = Time.Instant(secondsSinceUnixEpoch: 1_767_326_706)
            #expect(sweep.kind == .linux)
            #expect(sweep.run == "https://invented.example/runs/7")
            #expect(sweep.at == at)
            #expect(sweep.checks.map(\.repository) == ["stack/alpha", "stack/beta", "stack/gamma", "stack/delta", "stack/zeta"])
            #expect(sweep.checks.map(\.state) == [.green, .red, .excepted, .notrun, .notbuilt])
            #expect(sweep.checks.allSatisfy { $0.since == at })
            #expect(sweep.checks.first?.detail == "its tests pass")
            #expect(sweep.checks.allSatisfy { $0.kind == .linux && $0.at == at && $0.run == sweep.run })
            let measured = sweep.lint.filter(\.measured)
            #expect(measured.map(\.repository) == ["stack/alpha", "stack/alpha", "stack/alpha"])
            #expect(measured.map(\.tool) == [.swiftLinter, .swiftFormat, .swiftlint])
            #expect(measured.map(\.findings) == [5, 2, 0])
            #expect(measured.first?.head == Git.Object.ID(rawValue: "000000000000000000000000000000000000000a"))
            #expect(sweep.lint.filter { !$0.measured }.map(\.repository) == ["stack/beta", "stack/beta", "stack/beta"])
            #expect(sweep.results.map(\.reason) == [nil, .compile, nil, .time, .dependency])
            #expect(sweep.jobs.isEmpty)
        }

        @Test func `a result of another owner names it by its owner or as owner and name`() throws {
            let record = Sweep::Sweep.Record(
                header: Self.header(),
                results: [
                    Self.result("alpha", "a", .green),
                    Self.result("amazon-s3", "b", .green, owner: "rule-interfaces"),
                    Self.result("rule-works/delivery", "c", .red),
                ]
            )
            let sweep = try Self.parsed(record)
            #expect(sweep.checks.map(\.repository) == ["stack/alpha", "rule-interfaces/amazon-s3", "rule-works/delivery"])
        }

        @Test func `a record holds its timed measures, on the sweep's platform`() throws {
            let record = Sweep::Sweep.Record(
                header: Self.header(),
                measures: [
                    .init(
                        owner: "stack",
                        name: "alpha",
                        sha: Self.id("a"),
                        measures: [
                            .init(suite: "parse", metric: "wall", value: 5_000_000_000),
                            .init(suite: "answers", metric: "score", value: 870_000),
                            .init(suite: "Alpha", metric: "compile", value: 1_555),
                            .init(suite: "parse", metric: "files", value: 3),
                            .init(suite: "", metric: "cpu", value: 1),
                        ]
                    )
                ]
            )
            let sweep = try Self.parsed(record)
            #expect(sweep.measures.map(\.suite) == ["parse", "answers", "Alpha"])
            #expect(sweep.measures.map(\.metric) == [.wall, .score, .compile])
            #expect(sweep.measures.map(\.value) == [5_000_000_000, 870_000, 1_555])
            #expect(sweep.measures.allSatisfy { $0.platform == .linux && $0.repository == "stack/alpha" })
        }

        @Test func `a result with no owner is left out, and one under an earlier name is stored under the current one`() throws {
            let record = Sweep::Sweep.Record(
                header: Self.header(),
                results: [
                    Self.result("github", "a", .green, owner: ""),
                    Self.result("github", "a", .green, owner: "rule-interfaces"),
                    Self.result("old", "b", .green),
                ]
            )
            let sweep = try Census.Sweep(parsing: Array(record.json.serialize().utf8), organization: "stack", renamed: ["stack/old": "stack/new"])
            #expect(sweep.checks.map(\.repository) == ["rule-interfaces/github", "stack/new"])
        }

        static let recordWithHistory = Sweep::Sweep.Record(
            header: header(
                platform: "macos",
                run: "https://invented.example/runs/10",
                partial: true,
                rule: "abc",
                swift: "Apple Swift version 6.4",
                image: "Xcode 27.2",
                jobs: [
                    .init(
                        name: "sweep / rule",
                        queued: "2026-01-02T03:00:00Z",
                        started: "2026-01-02T03:00:10Z",
                        completed: "2026-01-02T03:05:00Z",
                        conclusion: "success",
                        runner: nil,
                        part: nil
                    ),
                    .init(
                        name: "sweep / Part (macos-1)",
                        queued: "2026-01-02T03:05:00Z",
                        started: "2026-01-02T03:35:00Z",
                        completed: "2026-01-02T04:00:00Z",
                        conclusion: "success",
                        runner: nil,
                        part: "macos-1"
                    ),
                ],
                parts: [
                    .init(id: "macos-1", tested: 2, members: 3, files: 40, build: 600, rounds: 1, test: 900),
                    .init(id: "macos-2", tested: 1, members: 1, files: 5),
                ]
            ),
            results: [
                result("alpha", "a", .red, "a test fails: its tests did not end within 1800 s", tests: 0, testing: 1_800),
                result("beta", "b", .red, "a test fails: Fatal error: x", tests: 4, testing: 12),
                result("gamma", "c", .green, "its tests pass", tests: 9),
            ],
            lint: [
                lint(
                    "alpha",
                    "a",
                    findings: ["swift-format": 7, "swiftlint": 1],
                    notes: ["swift-format": 0, "swiftlint": 2],
                    rules: [
                        .init(tool: "swift-format", rule: "format", severity: "error", findings: 7),
                        .init(tool: "swiftlint", rule: "explicit_init", severity: "warning", findings: 1),
                        .init(tool: "swiftlint", rule: "todo", severity: "note", findings: 2),
                        .init(tool: "swiftlint", rule: "force_cast", severity: "suppressed", findings: 3),
                    ],
                    unmeasured: ["swift-linter"]
                )
            ]
        )

        @Test(arguments: [("whole", true), ("narrow", false), ("again", false), ("probe", false), ("baseline", false)])
        func `only a sweep of the whole fleet is whole`(_ scope: String, _ isWhole: Bool) throws {
            let sweep = try Self.parsed(.init(header: Self.header(scope: scope)))
            #expect(sweep.whole == isWhole)
            #expect(sweep.header.whole == isWhole)
        }

        @Test func `a record holds its toolchain, jobs, reasons, test seconds and lint by rule, silenced findings apart`() throws {
            let sweep = try Self.parsed(Self.recordWithHistory)
            #expect(sweep.kind == .macos)
            #expect(sweep.started == Time.Instant(secondsSinceUnixEpoch: 1_767_322_800))
            #expect(sweep.partial)
            #expect(sweep.rule == "abc" && sweep.swift == "Apple Swift version 6.4" && sweep.image == "Xcode 27.2")
            #expect(sweep.jobs.map(\.name) == ["sweep / rule", "sweep / Part (macos-1)", "macos-2"])
            #expect(sweep.jobs.map(\.part) == [nil, "macos-1", "macos-2"])
            #expect(sweep.jobs[1].build == 600 && sweep.jobs[1].test == 900 && sweep.jobs[1].waited == 1_800)
            #expect(sweep.jobs[2].tested == 1 && sweep.jobs[2].queued == nil)
            #expect(sweep.results.map(\.reason) == [.timeout, .crash, nil])
            #expect(sweep.results.map(\.testSeconds) == [1_800, 12, nil])
            #expect(sweep.results.map(\.tests) == [0, 4, 9])
            #expect(
                sweep.lint.map { "\($0.tool) \($0.measured) \($0.findings) \($0.notes)" } == [
                    "swift-linter false 0 0", "swift-format true 7 0", "swiftlint true 1 2",
                ]
            )
            #expect(
                sweep.rules.map { "\($0.tool) \($0.rule) \($0.severity) \($0.findings)" } == [
                    "swift-format format error 7", "swiftlint explicit_init warning 1", "swiftlint todo note 2",
                    "swiftlint force_cast suppressed 3",
                ]
            )
        }

        static let recordWithGates = Sweep::Sweep.Record(
            header: header(platform: "linux-release", run: "https://invented.example/runs/12"),
            results: [result("alpha", "a", .green, "its tests pass")],
            allocations: [
                .init(
                    name: "alpha",
                    owner: "stack",
                    sha: id("a"),
                    state: .red,
                    detail: "a count did not hold",
                    over: 1,
                    remaining: 1,
                    failed: 0,
                    lines: [
                        .count(.init(target: "Alpha", call: "Alpha.init()", count: 0, expected: 0, verdict: "held", written: "generated")),
                        .count(.init(target: "Alpha", call: "Alpha.grow(_:)", count: 3, expected: 1, verdict: "over", written: "by hand")),
                        .uncounted(.init(target: "Alpha", declaration: "Alpha.map(_:)", reason: "generic", cause: "count by hand")),
                        .growth(.init(target: "Alpha", call: "Alpha.sum(_:)", size: 1024, small: 1, large: 1, light: 8224, heavy: 32800)),
                        .unmeasured(.init(target: "Alpha", call: "Alpha.tag(_:)", reason: "no sample value")),
                    ]
                ),
                .init(name: "beta", owner: "stack", sha: id("b"), state: .excepted, detail: "no public call", lines: []),
            ],
            validate: [check("alpha", "a", .green), check("beta", "b", .red, "README-family-unset")],
            readme: [.init(check: check("alpha", "a", .red, "2 findings"), findings: .init(generated: 1, stale: 1, notice: 0))]
        )

        @Test func `a record holds the checks of its gates and its allocation counts`() throws {
            let sweep = try Self.parsed(Self.recordWithGates)
            #expect(sweep.kind == .linuxRelease)
            #expect(sweep.results.count == 1)
            #expect(sweep.gates.map(\.kind) == [.allocations, .allocations, .validate, .validate, .readme])
            #expect(sweep.gates.map(\.state) == [.red, .excepted, .green, .red, .red])
            #expect(sweep.gates.last?.detail == "2 findings")
            #expect(sweep.checks.count == 6)
            #expect(sweep.counts.map(\.call) == ["Alpha.init()", "Alpha.grow(_:)"])
            #expect(sweep.counts.map(\.held) == [true, false])
            #expect(sweep.counts.map(\.count) == [0, 3])
            #expect(sweep.counts.allSatisfy { $0.repository == "stack/alpha" && $0.target == "Alpha" })
            #expect(sweep.uncounted.map(\.declaration) == ["Alpha.map(_:)"])
            #expect(sweep.uncounted.map(\.reason) == ["generic"])
            #expect(sweep.growth.map(\.call) == ["Alpha.sum(_:)"])
            #expect(sweep.growth.map(\.large.bytes) == [32800])
            #expect(sweep.growth.map(\.grows) == [.superlinear])
            #expect(sweep.unsized.map(\.declaration) == ["Alpha.tag(_:)"])
            #expect(sweep.unsized.map(\.reason) == ["no sample value"])
        }

        @Test func `a record holds the hop count of each repository`() throws {
            let sweep = try Self.parsed(
                .init(
                    header: Self.header(platform: "macos"),
                    hops: [
                        .init(
                            check: Self.check("alpha", "a", .green, "3 of 9 functions can change executor"),
                            key: "",
                            counts: .init(functions: 9, switches: 3, spawns: 1, unknown: 2, neither: 3)
                        ),
                        .init(check: Self.check("beta", "b", .notrun, "not built"), key: ""),
                    ]
                )
            )
            #expect(sweep.gates.map(\.kind) == [.hops, .hops])
            #expect(sweep.gates.map(\.state) == [.green, .notrun])
            #expect(sweep.hops.map(\.repository) == ["stack/alpha"])
            #expect(sweep.hops.map(\.switches) == [3])
            #expect(sweep.hops.map(\.neither) == [3])
        }

        @Test func `a reason is read from a result's state and detail`() {
            #expect(Census.Result.Reason(state: .green, detail: "its tests pass") == nil)
            #expect(Census.Result.Reason(state: .red, detail: "a test fails: ✘ Test x failed") == .test)
            #expect(Census.Result.Reason(state: .red, detail: "a test fails: Fatal error: index out of range") == .crash)
            #expect(Census.Result.Reason(state: .red, detail: "its tests did not end within 1800 s") == .timeout)
            #expect(Census.Result.Reason(state: .red, detail: "Sources/A/B.swift:3:1: error: cannot find 'x'") == .compile)
            #expect(Census.Result.Reason(state: .red, detail: "failed (2): `a`(), `b`()\nissues:\n✘ Test `a`() recorded an issue") == .test)
            #expect(Census.Result.Reason(state: .red, detail: "failed (1): `a`()\ntrapped: x.swift:1: Fatal error") == .crash)
            #expect(Census.Result.Reason(state: .red, detail: "error: a.swift:3:1: error: resolve failed (code 1)") == .compile)
            #expect(Census.Result.Reason(state: .notbuilt, detail: "it depends on beta: x") == .dependency)
            #expect(Census.Result.Reason(state: .notrun, detail: "its checkout could not be fetched at the sweep's head") == .fetch)
            #expect(Census.Result.Reason(state: .notrun, detail: "the part's time ran out before its tests ran alone") == .time)
            #expect(Census.Result.Reason(state: .notrun, detail: "rule codes compose failed: cannot read the manifest") == .tool)
        }

        @Test func `a day is spelled as a date`() {
            #expect(Census.Result.Day.date(0) == "1970-01-01")
            #expect(Census.Result.Day.date(Census.Result.Day.day(1_767_326_706)) == "2026-01-02")
            #expect(Census.Result.Day.day(-1) == -1)
        }

        @Test func `a record without lint has no lint counts`() throws {
            let sweep = try Self.parsed(.init(header: Self.header(platform: "linux-release")))
            #expect(sweep.kind == .linuxRelease)
            #expect(sweep.checks.isEmpty)
            #expect(sweep.lint.isEmpty)
        }

        @Test func `a lint result with sites gives the sites of its measured warnings and errors, and one without gives none`() throws {
            let file = try #require(Git.Path(rawValue: "Sources/A/A.swift"))
            let sweep = try Self.parsed(
                .init(
                    header: Self.header(),
                    lint: [
                        Self.lint(
                            "alpha",
                            "a",
                            findings: ["swift-linter": 2, "swift-format": 0, "swiftlint": 0],
                            rules: [.init(tool: "swift-linter", rule: "forwarder", severity: "warning", findings: 2)],
                            sites: [
                                .init(tool: "swift-linter", rule: "forwarder", severity: "warning", file: file, line: 3, column: 5, message: "a forwarder"),
                                .init(tool: "swift-linter", rule: "prose", severity: "note", file: file, line: 1, column: 1, message: "a note"),
                                .init(tool: "unknown-tool", rule: "x", severity: "error", file: file, line: 1, column: 1, message: "x"),
                            ]
                        ),
                        Self.lint("beta", "b", findings: ["swift-linter": 0, "swift-format": 0, "swiftlint": 0], sites: []),
                        Self.lint(
                            "gamma",
                            "c",
                            findings: ["swift-linter": 1, "swift-format": 0, "swiftlint": 0],
                            rules: [.init(tool: "swift-linter", rule: "forwarder", severity: "error", findings: 1)]
                        ),
                    ]
                )
            )
            #expect(sweep.sited == ["stack/alpha", "stack/beta"])
            let sites = sweep.sites.map { "\($0.repository) \($0.tool) \($0.rule) \($0.severity) \($0.file):\($0.line):\($0.column) \($0.message)" }
            #expect(sites == ["stack/alpha swift-linter forwarder warning Sources/A/A.swift:3:5 a forwarder"])
            #expect(sweep.sites.first?.head.rawValue == "000000000000000000000000000000000000000a")
            let parts = sweep.parts.compactMap { part -> String? in
                guard case .lint(let repository, _, _, let sites) = part else { return nil }
                return "\(repository) \(sites.map { "\($0.count)" } ?? "none")"
            }
            #expect(parts == ["stack/alpha 1", "stack/beta 0", "stack/gamma none"])
        }

        @Test(arguments: [
            header(platform: "linux-probe"), header(run: ""), header(finished: "yesterday"),
        ])
        func `a record of another platform, without a run or without a time is refused`(_ header: Sweep::Sweep.Header) {
            #expect(throws: Census.Inventory.Error.self) { try Self.parsed(.init(header: header)) }
        }

        @Test(arguments: [#"["linux"]"#, "not json"])
        func `a document that is no record is refused`(_ text: String) {
            #expect(throws: Census.Inventory.Error.self) { try Self.parsed(text) }
        }

        @Test(arguments: ["finished", "results", "unmeasured_tools", "small bytes", "cause", "hidden", "state"])
        func `a record that lacks a key is refused with the key's name, and none of it is read`(_ key: String) throws {
            var record = Self.recordWithGates
            record.lint = Self.recordWithHistory.lint
            let text = record.json.serialize().replacing("\"\(key)\":", with: "\"renamed\":")
            let error = try #require(throws: Census.Inventory.Error.self) { try Self.parsed(text) }
            guard case .sweep(let reason) = error else {
                Issue.record("\(error)")
                return
            }
            #expect(reason.contains("Missing required key: '\(key)'"))
        }
    }
#endif
