#if SQL
    import Cardinal
    public import Census
    import Git
    public import SQL
    import SQL_Macros
    public import Sweep
    import Tagged
    public import Time

    extension Census.Comparison {
        @Table("baselineResults")
        public struct Result: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let head: String
            public let kind: String
            public let state: String
            public let reason: String
            public let detail: String
            public let tests: Int?
            public let passed: Int?
            public let untested: String?
            public let unpassed: String?
            public let testSeconds: Int?
            public let seconds: Int?
            public let run: String
            public let at: Time.Instant

            public init(_ result: Census.Result) {
                repository = result.repository.underlying.lowercased()
                head = result.head.rawValue
                kind = result.kind.rawValue
                state = result.state.rawValue
                reason = result.reason?.rawValue ?? ""
                detail = result.state == .green ? "" : result.detail
                tests = result.tests.map { Int(clamping: $0) }
                passed = result.passed.map { Int(clamping: $0) }
                untested = result.untested
                unpassed = result.unpassed.map(Census.Stored.tests)
                testSeconds = result.testSeconds.map { Int(clamping: $0) }
                seconds = result.seconds.map { Int(clamping: $0) }
                run = result.run
                at = result.at
            }
        }
    }

    extension Census.Result {
        public init?(_ record: Census.Comparison.Result) {
            func cardinal(_ value: Int?) -> Cardinal? { value.flatMap { UInt(exactly: $0) }.map(Cardinal.init) }
            guard
                let head = Git.Object.ID(rawValue: record.head),
                let kind = Census.Check.Kind(rawValue: record.kind),
                let state = Census.Check.State(rawValue: record.state)
            else { return nil }
            self.init(
                repository: .init(record.repository),
                head: head,
                kind: kind,
                state: state,
                reason: Reason(rawValue: record.reason),
                detail: record.detail,
                tests: cardinal(record.tests),
                passed: cardinal(record.passed),
                untested: record.untested,
                unpassed: record.unpassed.flatMap(Census.Stored.unpassed),
                testSeconds: cardinal(record.testSeconds),
                seconds: cardinal(record.seconds),
                run: record.run,
                at: record.at
            )
        }
    }

    extension SQL.Where where From == Census.Comparison.Result {
        public func at(_ forks: SQL::SQL.Where<Census.Placement.Record>) -> Self {
            self.where { result in forks.where { $0.bases(result.head) }.exists() }
        }
    }

    extension Census.Comparison.Result {
        public static func of(_ repositories: [String], at head: String) -> SQL::SQL.SelectOf<Self> {
            Self.where { $0.repository.in(repositories) && $0.head.eq(head) }.order { ($0.kind, $0.at.desc(), $0.repository) }
        }

        public static func removal(of repository: String, at head: String) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.eq(repository) && $0.head.eq(head) }.delete()
        }

        public static func upsertion(_ rows: [Self]) -> SQL::SQL.Insert<Self, ()> {
            Self.insert(
                values: { rows },
                existing: { ($0.repository, $0.head, $0.kind) },
                where: { _ in return [] },
                doUpdate: { row, excluded in
                    row.state = excluded.state
                    row.reason = excluded.reason
                    row.detail = excluded.detail
                    row.tests = excluded.tests
                    row.passed = excluded.passed
                    row.untested = excluded.untested
                    row.unpassed = excluded.unpassed
                    row.testSeconds = excluded.testSeconds
                    row.seconds = excluded.seconds
                    row.run = excluded.run
                    row.at = excluded.at
                },
                where: { row, excluded in row.at.lte(excluded.at) }
            )
        }
    }
#endif

#if SQL
    extension Census.Comparison.Result {
        public static func unpassed(of repositories: [String], at heads: [String]) -> some SQL::SQL.Statement<(String, String, String, String?)> {
            Self.where { $0.repository.in(repositories) && $0.head.in(heads) }.select { ($0.repository, $0.head, $0.kind, $0.unpassed) }
        }
    }

    extension [Sweep::Sweep.Unpassed] {
        public init?(stored text: String) {
            guard let tests = Census.Stored.unpassed(text) else { return nil }
            self = tests
        }
    }
#endif
