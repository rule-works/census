#if Refresh
    public import Census
    import Census_Store
    import Git
    public import GitHub
    public import ISO_9075_Call_Level_Interface
    public import Time

    extension Census.Sweep {
        // UNFROZEN: the pass gains what it reads
        public struct Demand: Swift.Sendable {
            public let owner: GitHub.Owner.Login
            public let candidacy: @Sendable () async -> [Census.Candidacy]?
            public let requests: @Sendable () async -> [Census.Check.Request]?
            public let request: @Sendable ([Census.Check.Request]) async -> Swift.Bool
            public let start: @Sendable (_ workflow: Swift.String, _ only: [Swift.String]) async -> Swift.String?
            public let say: @Sendable (Swift.String) -> Swift.Void
            public let now: @Sendable () -> Time.Instant

            public init(
                owner: GitHub.Owner.Login,
                candidacy: @escaping @Sendable () async -> [Census.Candidacy]?,
                requests: @escaping @Sendable () async -> [Census.Check.Request]?,
                request: @escaping @Sendable ([Census.Check.Request]) async -> Swift.Bool,
                start: @escaping @Sendable (_ workflow: Swift.String, _ only: [Swift.String]) async -> Swift.String?,
                say: @escaping @Sendable (Swift.String) -> Swift.Void,
                now: @escaping @Sendable () -> Time.Instant
            ) {
                self.owner = owner
                self.candidacy = candidacy
                self.requests = requests
                self.request = request
                self.start = start
                self.say = say
                self.now = now
            }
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

        public func pass() async -> Passed {
            var passed = Passed()
            guard let all = await candidacy() else {
                say("sweep on demand: the candidates could not be read")
                return passed
            }
            guard let requests = await requests() else {
                say("sweep on demand: the requests could not be read")
                return passed
            }
            let at = now()
            let heads = Swift.Dictionary(all.compactMap { each in each.head.map { (each.repository.underlying.lowercased(), (head: $0, stale: each.stale)) } }) { first, _ in first }
            func key(_ repository: Swift.String, _ head: Git.Object.ID, _ kind: Census.Check.Kind) -> Swift.String { "\(repository.lowercased())\u{0}\(head)\u{0}\(kind)" }
            let asked = Swift.Set(requests.map { key($0.repository.underlying, $0.head, $0.kind) })
            let outstanding = requests.filter { request in
                guard let held = heads[request.repository.underlying.lowercased()] else { return false }
                return held.head == request.head && held.stale.contains(request.kind) && at.seconds - request.at.seconds < Self.running
            }
            let prefix = "\(owner.underlying.lowercased())/"
            let candidates = all.filter { $0.isCandidate && $0.repository.underlying.lowercased().hasPrefix(prefix) }
            passed.candidates = candidates.count
            for workflow in Self.workflows {
                var named: [Swift.String] = []
                var made: [Census.Check.Request] = []
                for candidate in candidates {
                    guard let head = candidate.head else { continue }
                    let kinds = workflow.kinds.filter { candidate.stale.contains($0) && !asked.contains(key(candidate.repository.underlying, head, $0)) }
                    guard !kinds.isEmpty else { continue }
                    named.append(Swift.String(candidate.repository.underlying.lowercased().dropFirst(prefix.count)))
                    made += kinds.map { .init(repository: candidate.repository, head: head, kind: $0, at: at) }
                }
                guard !named.isEmpty else { continue }
                guard workflow.only else {
                    passed.unstartable[workflow.file] = named
                    say("sweep on demand: \(named.count) candidates wait for \(workflow.file), which takes no input only: \(named.joined(separator: " "))")
                    continue
                }
                if outstanding.contains(where: { workflow.kinds.contains($0.kind) }) {
                    passed.running.append(workflow.file)
                    say("sweep on demand: \(workflow.file) runs for an earlier candidate; \(named.count) wait for the next pass")
                    continue
                }
                if let refused = await start(workflow.file, named) {
                    say("sweep on demand: \(workflow.file) did not start for \(named.joined(separator: " ")): \(refused)")
                    continue
                }
                passed.started[workflow.file] = named
                say("sweep on demand: started \(workflow.file) for \(named.joined(separator: " "))")
                if !(await request(made)) { say("sweep on demand: the start of \(workflow.file) could not be kept; a later pass may start it again") }
            }
            return passed
        }
    }

    extension Census.Sweep.Demand {
        public init<Database: ISO.`9075`.Database>(
            census database: Database,
            github: GitHub.API,
            owner: GitHub.Owner.Login = "rule-codes",
            say: @escaping @Sendable (Swift.String) -> Swift.Void,
            now: @escaping @Sendable () -> Time.Instant
        ) {
            let store = Census.Store(database)
            self.init(
                owner: owner,
                candidacy: {
                    guard let heads = try? await store.heads(), let placements = try? await store.placements(owner: nil, repository: nil) else { return nil }
                    let shown = Swift.Set(placements.filter { $0.visibility == .public }.map { $0.repository.description.lowercased() })
                    let repositories = heads.keys.filter { shown.contains($0.underlying.lowercased()) }.sorted { $0.underlying < $1.underlying }
                    return try? await store.candidacy(of: repositories)
                },
                requests: { try? await store.requests() },
                request: { made in (try? await store.request(made)) != nil },
                start: { workflow, only in
                    do throws(GitHub.Failure) {
                        try await github.workflows.dispatch(
                            GitHub.Repository.Slug(owner: owner, name: ".github"),
                            workflow: .file(workflow),
                            .init(ref: "main", inputs: ["only": only.joined(separator: " ")])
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
