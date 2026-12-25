#if Refresh
    public import Census
    import Census_Store
    import Git
    public import GitHub_API
    public import ISO_9075_3
    import Product_Macro
    public import Time

    extension Census.Sweep {
        // UNFROZEN: the pass gains what it reads
        @Memberwise
        public struct Demand: Swift.Sendable {
            public let owner: GitHub.API.Owner.Login
            public let standings: @Sendable () async -> [Census.Standing]?
            public let originals: @Sendable () async -> [Census.Original]?
            public let requests: @Sendable () async -> [Census.Check.Request]?
            public let request: @Sendable ([Census.Check.Request]) async -> Swift.Bool
            public let start: @Sendable (_ workflow: Swift.String, _ inputs: [Swift.String: Swift.String]) async -> Swift.String?
            public let say: @Sendable (Swift.String) -> Swift.Void
            public let now: @Sendable () -> Time.Instant
        }
    }

    extension Census.Sweep.Demand {
        public static var workflows: [Workflow] {
            [
                .init(file: "sweep-linux.yml", kinds: [.linux], only: true),
                .init(file: "sweep-macos.yml", kinds: [.macos], only: true),
                .init(file: "sweep-windows.yml", kinds: [.windows], only: true),
                .init(file: "sweep-embedded.yml", kinds: [.embedded], only: true),
                .init(file: "sweep-linux-release.yml", kinds: [.linuxRelease, .allocations, .validate], only: true),
                .init(file: "sweep-linux-default.yml", kinds: [.linuxDefault], only: true),
            ]
        }

        public static var running: Swift.Int64 { 12 * 3600 }

        static func inputs(_ only: [Swift.String]) -> [Swift.String: Swift.String] {
            ["only": only.joined(separator: " "), "again": "true"]
        }

        static func inputs(at originals: [Census.Original]) -> [Swift.String: Swift.String] {
            let names = originals.map { original in Swift.String(original.repository.underlying.split(separator: "/").last ?? "") }
            return ["only": names.joined(separator: " "), "at": zip(names, originals).map { "\($0)@\($1.baseline)" }.joined(separator: " ")]
        }

        static func going(_ runs: [GitHub.API.Workflow.Run.Summary]) -> Swift.String? {
            runs.first { run in run.status.map { $0 != .completed } ?? false }.map { "its run \($0.id) still goes" }
        }

        public func pass() async -> Passed {
            var passed = Passed()
            passed.originals = await measure()
            guard let all = await standings() else {
                say("sweep on demand: the standings could not be read")
                return passed
            }
            guard let requests = await requests() else {
                say("sweep on demand: the requests could not be read")
                return passed
            }
            let at = now()
            let red = Swift.Set(all.filter { $0.state == .notReady }.map { $0.repository.underlying.lowercased() })
            let waited = all.filter { $0.state == .rechecking && $0.head != nil }.map { standing in
                (
                    repository: standing.repository,
                    head: standing.head,
                    kinds: standing.waiting.compactMap(\.kind.gate),
                    isAboveFailure: standing.beneath.contains { red.contains($0.underlying.lowercased()) }
                )
            }
            let heads = Swift.Dictionary(waited.map { ($0.repository.underlying.lowercased(), (head: $0.head, kinds: $0.kinds)) }) { first, _ in first }
            func key(_ repository: Census.Repository.ID, _ head: Git.Object.ID, _ kind: Census.Check.Kind) -> Swift.String {
                "\(repository.underlying.lowercased())\u{0}\(head)\u{0}\(kind)"
            }
            let asked = Swift.Set(requests.filter { at.seconds - $0.at.seconds < Self.running }.map { key($0.repository, $0.head, $0.kind) })
            let prefix = "\(owner.underlying.lowercased())/"
            let outstanding = requests.filter { request in
                guard let held = heads[request.repository.underlying.lowercased()] else { return false }
                return request.repository.underlying.lowercased().hasPrefix(prefix) && held.head == request.head && held.kinds.contains(request.kind)
                    && at.seconds - request.at.seconds < Self.running
            }
            let candidates = waited.filter { !$0.kinds.isEmpty && $0.repository.underlying.lowercased().hasPrefix(prefix) }
            passed.candidates = candidates.count
            let lowest = candidates.filter { !$0.isAboveFailure }
            let above = candidates.filter(\.isAboveFailure)
            for workflow in Self.workflows {
                let file = workflow.file.description
                var named: [Swift.String] = []
                var made: [Census.Check.Request] = []
                let waits = lowest.contains { candidate in workflow.kinds.contains { candidate.kinds.contains($0) } }
                for candidate in waits ? lowest : above {
                    guard let head = candidate.head else { continue }
                    let kinds = workflow.kinds.filter { candidate.kinds.contains($0) && !asked.contains(key(candidate.repository, head, $0)) }
                    guard !kinds.isEmpty else { continue }
                    named.append(Swift.String(candidate.repository.underlying.lowercased().dropFirst(prefix.count)))
                    made += kinds.map { .init(repository: candidate.repository, head: head, kind: $0, at: at) }
                }
                guard !named.isEmpty else { continue }
                guard workflow.only else {
                    passed.unstartable[file] = named
                    say("sweep on demand: \(named.count) candidates wait for \(file), which takes no input only: \(named.joined(separator: " "))")
                    continue
                }
                if outstanding.contains(where: { workflow.kinds.contains($0.kind) }) {
                    passed.running.append(file)
                    say("sweep on demand: \(file) runs for an earlier candidate; \(named.count) wait for the next pass")
                    continue
                }
                if let refused = await start(file, Self.inputs(named)) {
                    say("sweep on demand: \(file) did not start for \(named.joined(separator: " ")): \(refused)")
                    continue
                }
                passed.started[file] = named
                say("sweep on demand: started \(file) for \(named.joined(separator: " "))")
                if !(await request(made)) { say("sweep on demand: the start of \(file) could not be kept; a later pass may start it again") }
            }
            return passed
        }

        func measure() async -> [Swift.String: [Swift.String]] {
            guard let originals = await originals(), let requests = await requests() else {
                say("sweep on demand: the forks' originals could not be read")
                return [:]
            }
            let at = now()
            var started: [Swift.String: [Swift.String]] = [:]
            for workflow in Self.workflows {
                guard let kind = workflow.kinds.first, workflow.kinds.count == 1 else { continue }
                let lacking = originals.filter { original in
                    original.missing(at: at).contains(kind)
                        && !requests.contains { request in
                            request.kind == kind && request.head == original.baseline && at.seconds - request.at.seconds < Self.running
                                && request.repository.underlying.lowercased() == original.repository.underlying.lowercased()
                        }
                }
                var taken: Swift.Set<Swift.String> = []
                let due = lacking.filter { taken.insert($0.repository.underlying.lowercased()).inserted }
                guard !due.isEmpty else { continue }
                let named = due.map(\.repository.underlying)
                let file = workflow.file.description
                if let refused = await start(file, Self.inputs(at: due)) {
                    say("sweep on demand: \(file) did not start for the originals of \(named.joined(separator: " ")): \(refused)")
                    continue
                }
                started[file] = named
                say("sweep on demand: started \(file) for the originals of \(named.joined(separator: " "))")
                if !(await request(due.map { .init(repository: $0.repository, head: $0.baseline, kind: kind, at: at) })) {
                    say("sweep on demand: the start of \(file) could not be kept; a later pass may start it again")
                }
            }
            return started
        }
    }

    extension Census.Sweep.Demand {
        public init<Database: ISO.`9075`.`3`.Database>(
            census database: Database,
            github: GitHub.API,
            owner: GitHub.API.Owner.Login = "rule-codes",
            say: @escaping @Sendable (Swift.String) -> Swift.Void,
            now: @escaping @Sendable () -> Time.Instant
        ) {
            let store = Census.Store(database)
            self.init(
                owner: owner,
                standings: {
                    guard let heads = try? await store.heads(), let placements = try? await store.placements(owner: nil, repository: nil) else { return nil }
                    let shown = Swift.Set(placements.filter { $0.visibility == .public }.map { $0.repository.description.lowercased() })
                    let repositories = heads.keys.filter { shown.contains($0.underlying.lowercased()) }.sorted { $0.underlying < $1.underlying }
                    return try? await store.standing(of: repositories)
                },
                originals: { try? await store.originals() },
                requests: { try? await store.requests() },
                request: { made in (try? await store.request(made)) != nil },
                start: { workflow, inputs in
                    do throws(GitHub.API.Failure) {
                        let sweeps = GitHub.API.Repository.Slug(owner: owner, name: ".github")
                        let runs = try await github.workflows.runs(.init(repository: sweeps, workflow: .file(workflow)))
                        if inputs["at"] == nil, let going = Self.going(runs.items) { return going }
                        try await github.workflows.dispatch(
                            sweeps,
                            workflow: .file(workflow),
                            .init(branch: "main", inputs: inputs)
                        )
                        return nil
                    } catch {
                        return "\(error)"
                    }
                },
                say: say,
                now: now
            )
        }
    }
#endif

#if Refresh
    extension Census.Readiness.Reason.Kind {
        var gate: Census.Check.Kind? {
            guard case .check(let kind) = self, kind.isGate else { return nil }
            return kind
        }
    }
#endif
