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
        static let newer = Git.Object.ID(rawValue: Swift.String(repeating: "c", count: 40))!

        static var gates: [Census.Check.Kind] { Census.Check.Kind.allCases.filter(\.isGate) }

        static func standing(
            _ repository: Census.Repository.ID,
            current: [Census.Check.Kind] = [],
            red: Census.Check.Kind? = nil,
            lint findings: Cardinal = 0
        ) -> Census.Standing {
            var failed: [Census.Readiness.Reason] = []
            if let red { failed.append(.init(kind: .check(red), state: .red, text: "red")) }
            if findings > 0 { failed.append(.init(kind: .check(.lint), state: .red, text: "lint")) }
            let waiting = gates.filter { !current.contains($0) && $0 != red }.map(Census.Readiness.Reason.unchecked)
            return .init(repository: repository, head: head, state: failed.isEmpty ? .rechecking : .notReady, failed: failed, waiting: waiting)
        }

        final class Fake: Swift.Sendable {
            // SAFETY: the closures of `Demand` run on any thread and the test reads them synchronously.
            let held: Mutex<[Census.Check.Request]> = .init([])
            // SAFETY: the closures of `Demand` run on any thread and the test reads them synchronously.
            let started: Mutex<[Swift.String]> = .init([])
            let refusing: Swift.Bool

            init(refusing: Swift.Bool = false) { self.refusing = refusing }

            func sweeping(_ standings: [Census.Standing], originals: [Census.Original] = [], at seconds: Swift.Int64 = 1_000) -> Demand {
                .init(
                    owner: "rule-codes",
                    standings: { standings },
                    originals: { originals },
                    requests: { self.held.withLock { $0 } },
                    request: { made in
                        self.held.withLock { $0 += made }
                        return true
                    },
                    start: { workflow, inputs in
                        if self.refusing { return "refused" }
                        self.started.withLock { $0.append("\(workflow) only=\(inputs["only"] ?? "")\(inputs["at"].map { " at=\($0)" } ?? "")") }
                        return nil
                    },
                    say: { _ in },
                    now: { .init(secondsSinceUnixEpoch: seconds) }
                )
            }
        }

        @Test func `a rechecking package gets one start per workflow that takes only, for the checks it waits for`() async {
            let fake = Fake()
            let passed = await fake.sweeping([Self.standing("rule-codes/alpha", current: [.linux])]).pass()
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
                Self.standing("rule-codes/alpha", lint: 3), Self.standing("rule-codes/beta", red: .macos), Self.standing("rule-forks/gamma"),
            ])
            .pass()
            #expect(fake.started.withLock { $0 } == [])
            #expect(passed.candidates == 0)
        }

        @Test func `a package above a failed one is asked for only when no other candidate waits for the workflow`() async {
            let fake = Fake()
            var above = Self.standing("rule-codes/beta", current: Self.gates.filter { $0 != .macos && $0 != .windows })
            above.beneath = ["rule-codes/alpha"]
            let lowest = Self.standing("rule-codes/gamma", current: Self.gates.filter { $0 != .macos })
            let passed = await fake.sweeping([Self.standing("rule-codes/alpha", red: .linux), above, lowest]).pass()
            #expect(passed.started["sweep-macos.yml"] == ["gamma"])
            #expect(passed.started["sweep-windows.yml"] == ["beta"])
            #expect(passed.candidates == 2)
        }

        @Test func `a second pass starts nothing again, and a later candidate waits while the run started for the first runs`() async {
            let fake = Fake()
            _ = await fake.sweeping([Self.standing("rule-codes/alpha", current: [.linux, .windows, .embedded, .linuxRelease, .allocations, .validate, .linuxDefault])]).pass()
            #expect(fake.started.withLock { $0 } == ["sweep-macos.yml only=alpha"])
            let again = await fake.sweeping([
                Self.standing("rule-codes/alpha", current: [.linux, .windows, .embedded, .linuxRelease, .allocations, .validate, .linuxDefault]),
                Self.standing("rule-codes/beta", current: [.linux, .windows, .embedded, .linuxRelease, .allocations, .validate, .linuxDefault]),
            ]).pass()
            #expect(fake.started.withLock { $0 } == ["sweep-macos.yml only=alpha"])
            #expect(again.running == ["sweep-macos.yml"])
            let recorded = await fake.sweeping([
                Self.standing("rule-codes/alpha", current: [.linux, .windows, .embedded, .macos, .linuxRelease, .allocations, .validate, .linuxDefault]),
                Self.standing("rule-codes/beta", current: [.linux, .windows, .embedded, .linuxRelease, .allocations, .validate, .linuxDefault]),
            ])
            .pass()
            #expect(recorded.started == ["sweep-macos.yml": ["beta"]])
            #expect(fake.started.withLock { $0 } == ["sweep-macos.yml only=alpha", "sweep-macos.yml only=beta"])
        }

        @Test func `a check asked of the same head long ago is asked again, because the inputs can change without the head`() async {
            let fake = Fake()
            let standing = [Self.standing("rule-codes/alpha", current: Self.gates.filter { $0 != .macos })]
            _ = await fake.sweeping(standing).pass()
            _ = await fake.sweeping(standing, at: 1_000 + Demand.running).pass()
            #expect(fake.started.withLock { $0 } == ["sweep-macos.yml only=alpha", "sweep-macos.yml only=alpha"])
        }

        static func original(_ repository: Census.Repository.ID, platforms: [Swift.String] = [], measured: [Census.Result] = []) -> Census.Original {
            .init(repository: repository, baseline: older, platforms: platforms, measured: measured)
        }

        @Test func `the original of a fork with a baseline is measured once on each platform, without a session`() async {
            let fake = Fake()
            let forks = [Self.original("rule-forks/Owner-Alpha"), Self.original("rule-forks/beta", platforms: ["apple"])]
            let passed = await fake.sweeping([], originals: forks).pass()
            #expect(
                fake.started.withLock { $0 } == [
                    "sweep-linux.yml only=Owner-Alpha at=Owner-Alpha@\(Self.older)",
                    "sweep-macos.yml only=Owner-Alpha beta at=Owner-Alpha@\(Self.older) beta@\(Self.older)",
                ]
            )
            #expect(passed.originals == ["sweep-linux.yml": ["rule-forks/Owner-Alpha"], "sweep-macos.yml": ["rule-forks/Owner-Alpha", "rule-forks/beta"]])
            #expect(await fake.sweeping([], originals: forks, at: 2_000).pass().originals.isEmpty)
            func result(_ repository: Census.Repository.ID, _ kind: Census.Check.Kind) -> Census.Result {
                .init(repository: repository, head: Self.older, kind: kind, state: .red, detail: "it does not build", unpassed: [], run: "", at: .init(secondsSinceUnixEpoch: 3_000))
            }
            let measured = [
                Self.original("rule-forks/Owner-Alpha", measured: [result("rule-forks/owner-alpha", .linux), result("rule-forks/owner-alpha", .macos)]),
                Self.original("rule-forks/beta", platforms: ["apple"]),
            ]
            let later = await fake.sweeping([], originals: measured, at: 1_000 + Demand.running).pass()
            #expect(later.originals == ["sweep-macos.yml": ["rule-forks/beta"]])
        }

        @Test func `two baselines of one fork are measured in two starts, each once`() async {
            let fake = Fake()
            let newer = Census.Original(repository: "rule-forks/alpha", baseline: Self.newer, platforms: ["linux"], measured: [])
            let forks = [newer, Self.original("rule-forks/alpha", platforms: ["linux"])]
            _ = await fake.sweeping([], originals: forks).pass()
            #expect(fake.started.withLock { $0 } == ["sweep-linux.yml only=alpha at=alpha@\(Self.newer)"])
            _ = await fake.sweeping([], originals: forks, at: 1_100).pass()
            #expect(fake.started.withLock { $0 }.last == "sweep-linux.yml only=alpha at=alpha@\(Self.older)")
            _ = await fake.sweeping([], originals: forks, at: 1_200).pass()
            #expect(fake.started.withLock { $0 }.count == 2)
        }

        @Test func `a start that is refused is not kept, so a later pass tries it again`() async {
            let fake = Fake(refusing: true)
            _ = await fake.sweeping([Self.standing("rule-codes/alpha")]).pass()
            #expect(fake.held.withLock { $0 } == [])
        }
    }
#endif
