#if SQL
    import Cardinal
    public import Census
    import Git
    public import SQL
    public import Time
    import SQL_Macros
    public import Tagged

    extension Census.Result {
        @Table("results")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let sweep: Int
            public let repository: String
            public let head: String
            public let state: String
            public let reason: String
            public let detail: String
            public let tests: Int?
            public let passed: Int?
            public let untested: String?
            public let unpassed: String?
            public let testSeconds: Int?
            public let seconds: Int?

            public init(_ result: Census.Result, sweep: Census.Sweep.ID) {
                self.sweep = sweep.underlying
                repository = result.repository.underlying.lowercased()
                head = result.head.rawValue
                state = result.state.rawValue
                reason = result.reason?.rawValue ?? ""
                detail = result.state == .green ? "" : result.detail
                tests = result.tests.map { Int(clamping: $0) }
                passed = result.passed.map { Int(clamping: $0) }
                untested = result.untested
                unpassed = result.unpassed.map(Census.Stored.tests)
                testSeconds = result.testSeconds.map { Int(clamping: $0) }
                seconds = result.seconds.map { Int(clamping: $0) }
            }
        }
    }

    extension Census.Result {
        public init?(_ record: Record, of sweep: Census.Sweep.Held) {
            func cardinal(_ value: Int?) -> Cardinal? { value.flatMap { UInt(exactly: $0) }.map(Cardinal.init) }
            guard
                let head = Git.Object.ID(rawValue: record.head),
                let state = Census.Check.State(rawValue: record.state)
            else { return nil }
            self.init(
                repository: .init(record.repository),
                head: head,
                kind: sweep.kind,
                state: state,
                reason: Reason(rawValue: record.reason),
                detail: record.detail,
                tests: cardinal(record.tests),
                passed: cardinal(record.passed),
                untested: record.untested,
                unpassed: record.unpassed.flatMap(Census.Stored.unpassed),
                testSeconds: cardinal(record.testSeconds),
                seconds: cardinal(record.seconds),
                run: sweep.run,
                at: sweep.at
            )
        }
    }

    extension Census.Result.Record.Definition {
        var proven: some SQL::SQL.Query.Expression<Bool> {
            let ran: some SQL::SQL.Query.Expression<Bool> = tests.gt(Int?.some(0)) && passed.is(tests)
            let builds: some SQL::SQL.Query.Expression<Bool> = untested.isNot(nil) && untested.isNot("")
            return ran || builds
        }
    }

    extension Census.Result.Record {
        public static var keys: some SQL::SQL.Statement<(Int, String)> {
            Self.order { ($0.sweep, $0.repository) }.select { ($0.sweep, $0.repository) }
        }

        public static func of(kind: String) -> SQL::SQL.Where<Self> {
            Self.where { $0.sweep.in(Census.Sweep.Record.where { $0.kind.eq(kind) }.select { $0.id }) }
        }

        public static func of(kind: String, from: Time.Instant, to: Time.Instant) -> SQL::SQL.Where<Self> {
            Self.where { $0.sweep.in(Census.Sweep.Record.of(kind: kind, from: from, to: to).select { $0.id }) }
        }

        public static func of(kind: String, outside newest: Cardinal) -> SQL::SQL.Where<Self> {
            let kept = Census.Sweep.Record.newest(kind: kind, count: Int(clamping: newest))
            return Self.where { $0.sweep.in(Census.Sweep.Record.where { $0.kind.eq(kind) && !$0.id.in(kept) }.select { $0.id }) }
        }

        public static func of(sweep: Census.Sweep.ID) -> SQL::SQL.Where<Self> {
            Self.where { $0.sweep.eq(sweep.underlying) }
        }

        public static func states(of sweeps: some SQL::SQL.Statement<Int>) -> some SQL::SQL.Statement<(Int, String, String, String)> {
            Self.where { $0.sweep.in(sweeps) }.select { ($0.sweep, $0.repository, $0.head, $0.state) }
        }

        public static func of(repository: String) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.eq(repository) }
        }

        public static func removal(of sweep: Census.Sweep.ID, keeping repositories: [String]) -> SQL::SQL.DeleteOf<Self> {
            if repositories.isEmpty { return Self.where { $0.sweep.eq(sweep.underlying) }.delete() }
            return Self.where { $0.sweep.eq(sweep.underlying) && !$0.repository.in(repositories) }.delete()
        }
    }
#endif

#if SQL
    extension Census.Result.Record {
        public static func upsertion(_ rows: [Self]) -> SQL::SQL.Insert<Self, ()> {
            Self.insert(
                values: { rows },
                existing: { ($0.repository, $0.sweep) },
                doUpdate: { row, excluded in
                    row.head = excluded.head
                    row.state = excluded.state
                    row.reason = excluded.reason
                    row.detail = excluded.detail
                    row.tests = excluded.tests
                    row.passed = excluded.passed
                    row.untested = excluded.untested
                    row.unpassed = excluded.unpassed
                    row.testSeconds = excluded.testSeconds
                    row.seconds = excluded.seconds
                }
            )
        }
    }
#endif

#if SQL
    extension Census.Result.Record {
        public static func unpassed(
            of repositories: [String],
            at heads: [String]
        ) -> some SQL::SQL.Statement<(String, String, String, String, String?)> {
            Census.Result.Record
                .join(Census.Sweep.Record.all) { r, s in
                    let found: some SQL::SQL.Query.Expression<Bool> = r.sweep.eq(s.id) && r.repository.in(repositories)
                    return found && r.head.in(heads)
                }
                .select { r, s in (r.repository, r.head, s.kind, s.run, r.unpassed) }
        }
    }
#endif
