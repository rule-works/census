#if SQL
    import Cardinal
    public import Census
    import Git
    public import SQL
    import SQL_Macros
    import Sweep
    import Tagged
    public import Time

    extension Census.Measured {
        @Table("measured")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let kind: String
            public let key: String
            public let head: String
            public let content: String
            public let beneath: String
            public let outside: String
            public let compiler: String
            public let machine: String
            public let judge: String
            public let state: String
            public let detail: String
            public let tests: Int?
            public let passed: Int?
            public let untested: String?
            public let run: String
            public let at: Time.Instant

            public init(_ measured: Census.Measured) {
                repository = measured.repository.underlying.lowercased()
                kind = measured.kind.rawValue
                key = measured.measurement.key
                head = measured.head.rawValue
                content = measured.measurement.content
                beneath = measured.measurement.beneath
                outside = measured.measurement.outside
                compiler = measured.measurement.compiler
                machine = measured.measurement.machine
                judge = measured.measurement.check
                state = measured.state.rawValue
                detail = measured.state == .green ? "" : measured.detail
                tests = measured.tests.map { Int(clamping: $0) }
                passed = measured.passed.map { Int(clamping: $0) }
                untested = measured.untested
                run = measured.run
                at = measured.at
            }
        }
    }

    extension Census.Measured {
        public init?(_ record: Record) {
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
                measurement: .init(
                    key: record.key,
                    content: record.content,
                    beneath: record.beneath,
                    outside: record.outside,
                    compiler: record.compiler,
                    machine: record.machine,
                    check: record.judge
                ),
                state: state,
                detail: record.detail,
                tests: cardinal(record.tests),
                passed: cardinal(record.passed),
                untested: record.untested,
                run: record.run,
                at: record.at
            )
        }
    }

    extension Census.Measured.Record {
        public static func upsertion(_ rows: [Self]) -> SQL::SQL.Insert<Self, ()> {
            let verdicts = Census.Check.State.allCases.filter(\.isVerdict).map(\.description)
            return Self.insert(
                values: { rows },
                existing: { ($0.repository, $0.kind, $0.key) },
                where: { _ in return [] },
                doUpdate: { row, excluded in
                    row.head = excluded.head
                    row.state = excluded.state
                    row.detail = excluded.detail
                    row.tests = excluded.tests
                    row.passed = excluded.passed
                    row.untested = excluded.untested
                    row.run = excluded.run
                    row.at = excluded.at
                },
                where: { row, excluded in
                    (excluded.state.in(verdicts) && (!row.state.in(verdicts) || row.at.lte(excluded.at)))
                        || (!row.state.in(verdicts) && row.at.lte(excluded.at))
                }
            )
        }

        public static var newest: SQL::SQL.SelectOf<Self> {
            let verdicts = Census.Check.State.allCases.filter(\.isVerdict).map(\.description)
            return Self.where { $0.state.in(verdicts) }.newest(per: { ($0.repository, $0.kind) }, by: { ($0.at, $0.key) })
        }

        public static func ages(of repositories: [String]) -> some SQL::SQL.Statement<(String, String, String)> {
            Self.where { $0.repository.in(repositories) }
                .order { ($0.repository, $0.kind, $0.at.desc(), $0.key) }
                .select { ($0.repository, $0.kind, $0.key) }
        }

        public static func removal(of keys: [String], in repositories: [String]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.in(repositories) && $0.key.in(keys) }.delete()
        }
    }

    extension SQL::SQL.Where where From == Census.Measured.Record {
        public func keyed(_ keys: [String]) -> Self {
            self.where { $0.key.in(keys) }
        }
    }
#endif
