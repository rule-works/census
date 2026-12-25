#if Store && Rules
    public import Census
    import Census_Rules
    import Census_Store
    import Git
    import GitHub_API
    public import ISO_9075_3
    import SQL
    import SQL_Migrations
    import Sweep
    import Tagged
    import Time
    import Version
    import Package
    import Package_Manager_Model

    extension Census.Laws {
        public static func exceptions<Database: ISO.`9075`.`3`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: Swift.String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            func at(_ seconds: Swift.Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }
            let store = Census.Store(database)
            do throws(SQL.Migrator<Database>.Error) {
                try await store.install()
            } catch {
                return [.init(law: "the schema installs", expected: "no error", actual: "\(error)")]
            }
            var facts = Census.Revision.Facts(
                revision: .init(repository: .init(id: .init("stack/alpha"), origin: nil, organization: "stack"), commit: .invented(1)),
                source: .init(content: "alpha-1", named: [])
            )
            facts.packages = [.init(id: .init("stack/alpha"), name: .init("alpha"), tools: .init(major: 6, minor: 4, patch: 0))]
            _ = try await store.ingest(.init(name: "excepting", at: at(1), revisions: [facts]))
            guard
                let (repository, read) = try await store.heads().min(by: { $0.key.underlying < $1.key.underlying }),
                let head = Git.Object.ID(rawValue: read),
                let slug = GitHub.API.Repository.Slug(repository.underlying)
            else {
                return [.init(law: "a reading holds a head", expected: "a head", actual: "none")]
            }
            let measured = Census.Check.Kind.allCases.filter(\.isGate).map { kind -> Census.Measured in
                let state: Census.Check.State =
                    switch kind {
                    case .windows: .excepted
                    case .embedded: .offplatform
                    case .allocations: .empty
                    default: .green
                    }
                return .init(
                    repository: repository,
                    head: head,
                    kind: kind,
                    measurement: .init(content: "alpha-1", beneath: [:], outside: [:], compiler: "swift 6.4", machine: "image-1", check: kind.rawValue),
                    state: state,
                    detail: "",
                    tests: 1,
                    passed: state == .green ? 1 : 0,
                    run: "https://invented.example/excepting",
                    at: at(100)
                )
            }
            let counts = Census.Lint.Tool.allCases.map { tool in
                Census.Lint(repository: repository, head: head, tool: tool, measured: true, findings: 0, notes: 0, run: "https://invented.example/excepting", at: at(100))
            }
            _ = try await store.record(.init(kind: .linux, run: "https://invented.example/excepting", at: at(100), results: [], lint: counts, measured: measured))
            func ready() async throws(ISO.`9075`.`3`.Error) -> [Swift.String] {
                _ = try await store.standings(at: at(200))
                return try await store.readiness(of: [repository]).first?.missing ?? ["no answer"]
            }
            expect("an excepted check without an exception does not pass", try await ready(), ["windows: exception without an open issue"])
            _ = try await store.place(
                .init(owners: [slug.owner], placements: [.init(repository: slug, visibility: .public, archived: false, statement: .init(class: .atom))], at: at(1), complete: true)
            )
            guard let issue = Census.Exception.Issue("stack/alpha#7") else { return violations }
            let stated = Census.Repository.Statement(exceptions: [.init(kind: .windows, issue: issue, who: "law")])
            expect("an exception is stated", try await store.state([(slug, .init(stated, naming: [.exceptions]))], at: at(10)), .success(1))
            let unread = Census.Exception.Held(repository: repository, exception: .init(kind: .windows, issue: issue, who: "law", at: at(10)), state: nil)
            expect("a stated exception takes the time of its statement, and its issue is not read", try await store.exceptions(), [unread])
            expect("an exception whose issue is not read does not pass", try await ready(), ["windows: exception without an open issue"])
            expect("a stated exception leaves the rest of the row", try await store.placements().first?.statement.class, .atom)
            expect("an issue's state is kept", try await store.issues([(issue, .open)], at: at(20)), 1)
            expect("an exception whose issue is open passes", try await ready(), [])
            expect(
                "readiness lists the exception with its issue",
                try await store.readiness(of: [repository]).first?.exceptions,
                [.init(repository: repository, exception: unread.exception, state: .open)]
            )
            _ = try await store.issues([(issue, .closed)], at: at(30))
            expect("an exception whose issue is closed does not pass", try await ready(), ["windows: exception without an open issue"])
            _ = try await store.issues([(issue, .open)], at: at(25))
            expect("an earlier read of an issue keeps a later one", try await store.exceptions().map(\.state), [.closed])
            _ = try await store.state([(slug, .init(stated, naming: [.exceptions]))], at: at(40))
            expect("an exception stated again keeps its time", try await store.exceptions().map(\.exception.at), [at(10)])
            _ = try await store.state([(slug, .init(.init(), naming: [.exceptions]))], at: at(50))
            expect("an empty list clears the exceptions", try await store.exceptions(), [])
            return violations
        }
    }
#endif
