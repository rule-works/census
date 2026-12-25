#if Store && Rules
    import Cardinal
    public import Census
    import Census_Store
    import Git
    public import ISO_9075_3
    import Package
    import Package_Manager_Model
    import Sweep
    import Tagged
    import Time
    import Version

    extension Census.Laws {
        public static func settings<Database: ISO.`9075`.`3`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: Swift.String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let store = Census.Store(database)
            do throws(any Swift.Error) {
                try await store.install()
            } catch {
                return [.init(law: "the schema installs", expected: "no error", actual: "\(error)")]
            }
            func at(_ seconds: Swift.Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }
            let syntax = "swiftlang/swift-syntax"
            func setting(
                compiler: Swift.String = "swift 6.4",
                machine: Swift.String = "image-1",
                check: Swift.String = "check-1",
                from outside: Swift.String = "604"
            ) -> Census.Standing.Setting {
                .init(kind: .linux, compiler: compiler, machine: machine, check: check, outside: [syntax: outside], run: "", at: at(0))
            }
            let first = setting()
            let newer = setting(compiler: "swift 6.5", machine: "image-2", check: "check-2", from: "605")
            let measured = ["low", "high", "older", "plain"]
            var contents = ["low": "low-1", "high": "high-1", "older": "older-1", "plain": "plain-1"]
            var heads: [Swift.String: Swift.UInt] = ["low": 1, "high": 1, "older": 1, "plain": 1]
            func read(_ run: Swift.Int64) async throws(ISO.`9075`.`3`.Error) {
                let revisions = contents.keys.sorted().map { name -> Census.Revision.Facts in
                    let slug = "stack/\(name)"
                    var facts = Census.Revision.Facts(
                        revision: .init(repository: .init(id: .init(slug), origin: nil, organization: "stack"), commit: .invented(heads[name] ?? 1)),
                        source: .init(content: contents[name] ?? "", named: name == "high" ? ["stack/low"] : [])
                    )
                    facts.packages = [.init(id: .init(slug), name: .init(name), tools: .init(major: 6, minor: 4, patch: 0))]
                    return facts
                }
                _ = try await store.ingest(.init(name: "run \(run)", at: at(run), revisions: revisions))
            }
            func record(
                _ seconds: Swift.Int64,
                _ names: [Swift.String],
                with setting: Census.Standing.Setting,
                whole: Swift.Bool = false,
                state: Census.Check.State = .green
            ) async throws(ISO.`9075`.`3`.Error) {
                let run = "https://invented.example/settings/\(seconds)"
                let rows = names.flatMap { name in
                    Census.Check.Kind.allCases.filter(\.isGate).map { kind in
                        Census.Measured(
                            repository: .init("stack/\(name)"),
                            head: .invented(heads[name] ?? 1),
                            kind: kind,
                            measurement: .init(
                                content: contents[name] ?? "",
                                beneath: name == "high" ? ["low": contents["low"] ?? ""] : [:],
                                outside: [syntax: name == "plain" ? "unresolved" : name == "older" ? "509" : setting.outside[syntax] ?? ""],
                                compiler: setting.compiler,
                                machine: setting.machine,
                                check: setting.check
                            ),
                            state: state,
                            detail: "",
                            tests: 1,
                            passed: state == .green ? 1 : 0,
                            run: run,
                            at: at(seconds)
                        )
                    }
                }
                let lint = names.flatMap { name in
                    Census.Lint.Tool.allCases.map { tool in
                        Census.Lint(
                            repository: .init("stack/\(name)"),
                            head: .invented(heads[name] ?? 1),
                            tool: tool,
                            measured: true,
                            findings: 0,
                            notes: 0,
                            run: run,
                            at: at(seconds)
                        )
                    }
                }
                _ = try await store.record(.init(kind: .linux, run: run, at: at(seconds), whole: whole, results: [], lint: lint, measured: rows))
            }
            func waiting(_ seconds: Swift.Int64) async throws(ISO.`9075`.`3`.Error) -> [Swift.String: Swift.Set<Census.Readiness.Cause>] {
                Swift.Dictionary(
                    uniqueKeysWithValues: try await store.standings(at: at(seconds)).filter { $0.state != .ready }.map { standing in
                        (Swift.String(standing.repository.underlying.dropFirst("stack/".count)), Swift.Set(standing.waiting.flatMap(\.causes)))
                    }
                )
            }
            func waits() async throws(ISO.`9075`.`3`.Error) -> [Census.Readiness.Wait] {
                .init(try await store.readiness(of: contents.keys.sorted().map { .init("stack/\($0)") }))
            }

            try await read(100)
            try await record(200, ["low", "high", "plain"], with: first)
            try await record(210, ["older"], with: first)
            expect(
                "until a kind is stated, what most packages hold counts, and a package that names another version waits for it",
                try await waiting(220),
                ["older": [.outside]]
            )
            try await record(230, ["low"], with: newer)
            expect("a run over one package with another compiler, machine, check and package from outside turns nothing before that", try await waiting(240), ["older": [.outside]])

            try await record(300, measured, with: first, whole: true)
            expect("a whole sweep states what counts, and the version each package's own requirement led to", try await waiting(310), [:])
            expect("nothing waits, and no cause is counted", try await waits(), [])
            try await record(320, ["low"], with: newer)
            try await record(330, ["low", "high"], with: newer)
            expect("a run over named packages changes the state of none", try await waiting(340), [:])

            let changes: [(setting: Census.Standing.Setting, cause: Census.Readiness.Cause)] = [
                (setting(check: "check-2"), .check), (setting(compiler: "swift 6.5"), .compiler), (setting(machine: "image-2"), .machine),
            ]
            for (index, change) in changes.enumerated() {
                let start = 400 + Swift.Int64(index) * 100
                try await record(start, measured, with: first)
                try await record(start + 10, measured, with: change.setting, whole: true, state: .notrun)
                let all = Swift.Dictionary(uniqueKeysWithValues: measured.map { ($0, Swift.Set([change.cause])) })
                expect("a stated new \(change.cause.rawValue) moves every package to rechecking with that cause", try await waiting(start + 20), all)
                expect("a flip of the whole fleet is one count with one cause: \(change.cause.rawValue)", try await waits(), [.init(cause: change.cause, packages: 4)])
                try await record(start + 5, measured, with: first, whole: true, state: .notrun)
                expect("an older whole sweep that arrives later states nothing", try await waiting(start + 30), all)
                try await record(start + 40, measured, with: change.setting)
                expect("a run with what is stated answers it", try await waiting(start + 50), [:])
            }

            try await record(800, measured, with: first, whole: true)
            try await record(810, measured, with: setting(from: "605"), whole: true, state: .notrun)
            expect(
                "a new version from outside is waited for by who takes it, and neither by who requires another nor by whose run took none",
                try await waiting(820),
                ["low": [.outside], "high": [.outside]]
            )
            expect("both are counted under it", try await waits(), [.init(cause: .outside, packages: 2)])
            try await record(830, measured, with: setting(from: "605"))
            expect("a run that names it answers it", try await waiting(840), [:])

            contents["low"] = "low-2"
            contents["new"] = "new-1"
            heads["low"] = 2
            try await read(900)
            expect(
                "a package waits for its own code, for the code beneath it, or because it was never measured",
                try await waiting(910),
                ["low": [.code], "high": [.beneath], "new": [.unmeasured]]
            )
            expect(
                "each cause has its count",
                try await waits(),
                [.init(cause: .code, packages: 1), .init(cause: .beneath, packages: 1), .init(cause: .unmeasured, packages: 1)]
            )
            return violations
        }
    }
#endif
