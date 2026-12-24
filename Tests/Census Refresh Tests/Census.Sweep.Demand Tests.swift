#if Refresh
    import Cardinal
    import Census
    @testable import Census_Refresh
    import Git
    import GitHub_API
    import Synchronization
    import Testing
    import Time

    @Suite(.timeLimit(.minutes(1))) struct `Census.Sweep.Demand Tests` {
        typealias Demand = Census.Sweep.Demand

        static let head = Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))!
        static let older = Git.Object.ID(rawValue: Swift.String(repeating: "b", count: 40))!

        static var gates: [Census.Check.Kind] { Census.Check.Kind.allCases.filter(\.isGate) }

        static func candidacy(_ repository: Census.Repository.ID, current: [Census.Check.Kind] = [], red: Census.Check.Kind? = nil, lint findings: Cardinal = 0) -> Census.Candidacy {
            var checks = gates.map {
                Census.Check(repository: repository, head: older, kind: $0, state: $0 == red ? .red : .green, detail: "", tests: 1, passed: 1, run: "", at: .init(secondsSinceUnixEpoch: 1))
            }
            checks += current.map { Census.Check(repository: repository, head: head, kind: $0, state: .green, detail: "", tests: 1, passed: 1, run: "", at: .init(secondsSinceUnixEpoch: 2)) }
            let lint = Census.Lint.Tool.allCases.map {
                Census.Lint(repository: repository, head: head, tool: $0, findings: $0 == .swiftLinter ? findings : 0, run: "", at: .init(secondsSinceUnixEpoch: 2))
            }
            return .init(repository: repository, head: head, checks: checks, lint: lint)
        }

        final class Fake: Swift.Sendable {
            // SAFETY: the closures of `Demand` run on any thread and the test reads them synchronously.
            let held: Mutex<[Census.Check.Request]> = .init([])
            // SAFETY: the closures of `Demand` run on any thread and the test reads them synchronously.
            let started: Mutex<[Swift.String]> = .init([])
            let refusing: Swift.Bool

            init(refusing: Swift.Bool = false) { self.refusing = refusing }

            func sweeping(_ candidacy: [Census.Candidacy], at seconds: Swift.Int64 = 1_000) -> Demand {
                .init(
                    owner: "rule-codes",
                    candidacy: { candidacy },
                    requests: { self.held.withLock { $0 } },
                    request: { made in
                        self.held.withLock { $0 += made }
                        return true
                    },
                    start: { workflow, only in
                        if self.refusing { return "refused" }
                        self.started.withLock { $0.append("\(workflow) only=\(only.joined(separator: " "))") }
                        return nil
                    },
                    say: { _ in },
                    now: { .init(secondsSinceUnixEpoch: seconds) }
                )
            }
        }

        @Test func `a candidate with green results at an older head gets one start per workflow that takes only`() async {
            let fake = Fake()
            let passed = await fake.sweeping([Self.candidacy("rule-codes/alpha", current: [.linux])]).pass()
            #expect(
                fake.started.withLock { $0 } == [
                    "sweep-macos.yml only=alpha", "sweep-windows.yml only=alpha", "sweep-embedded.yml only=alpha",
                    "sweep-linux-release.yml only=alpha", "sweep-linux-default.yml only=alpha",
                ]
            )
            #expect(passed.unstartable.isEmpty)
            #expect(fake.held.withLock { $0 }.map(\.kind) == [.macos, .windows, .embedded, .linuxRelease, .allocations, .validate, .linuxDefault])
        }

        @Test func `a sweep that still goes holds the next start, and a start asks for results that census takes`() {
            #expect(Demand.going([.init(id: 3, status: .completed), .init(id: 2, status: .completed)]) == nil)
            #expect(Demand.going([.init(id: 3, status: .completed), .init(id: 2, status: .pending)]) != nil)
            #expect(Demand.going([.init(id: 3, status: .queued)]) != nil)
            #expect(Demand.inputs(["alpha", "beta"]) == ["only": "alpha beta", "again": "true"])
        }

        @Test func `a repository with lint findings, a red result or another owner gets no start`() async {
            let fake = Fake()
            let passed = await fake.sweeping([
                Self.candidacy("rule-codes/alpha", lint: 3), Self.candidacy("rule-codes/beta", red: .macos), Self.candidacy("rule-forks/gamma"),
            ])
            .pass()
            #expect(fake.started.withLock { $0 } == [])
            #expect(passed.candidates == 0)
        }

        @Test func `a second pass starts nothing again, and a later candidate waits while the run started for the first runs`() async {
            let fake = Fake()
            _ = await fake.sweeping([Self.candidacy("rule-codes/alpha", current: [.linux, .windows, .embedded, .linuxRelease, .allocations, .validate, .linuxDefault])]).pass()
            #expect(fake.started.withLock { $0 } == ["sweep-macos.yml only=alpha"])
            let again = await fake.sweeping([
                Self.candidacy("rule-codes/alpha", current: [.linux, .windows, .embedded, .linuxRelease, .allocations, .validate, .linuxDefault]),
                Self.candidacy("rule-codes/beta", current: [.linux, .windows, .embedded, .linuxRelease, .allocations, .validate, .linuxDefault]),
            ]).pass()
            #expect(fake.started.withLock { $0 } == ["sweep-macos.yml only=alpha"])
            #expect(again.running == ["sweep-macos.yml"])
            let recorded = await fake.sweeping([
                Self.candidacy("rule-codes/alpha", current: [.linux, .windows, .embedded, .macos, .linuxRelease, .allocations, .validate, .linuxDefault]),
                Self.candidacy("rule-codes/beta", current: [.linux, .windows, .embedded, .linuxRelease, .allocations, .validate, .linuxDefault]),
            ])
            .pass()
            #expect(recorded.started == ["sweep-macos.yml": ["beta"]])
            #expect(fake.started.withLock { $0 } == ["sweep-macos.yml only=alpha", "sweep-macos.yml only=beta"])
        }

        @Test func `a start that is refused is not kept, so a later pass tries it again`() async {
            let fake = Fake(refusing: true)
            _ = await fake.sweeping([Self.candidacy("rule-codes/alpha")]).pass()
            #expect(fake.held.withLock { $0 } == [])
        }
    }
#endif
