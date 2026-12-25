#if SQL
    public import Census
    import Git
    import JSON
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Standing {
        @Table("standings")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let head: String
            public let state: String
            public let failed: String
            public let waiting: String
            public let beneath: String
            public let readied: Time.Instant?

            public init(_ standing: Census.Standing) {
                repository = standing.repository.underlying.lowercased()
                head = standing.head?.rawValue ?? ""
                state = standing.state.rawValue
                failed = standing.failed.json.serialize()
                waiting = standing.waiting.json.serialize()
                beneath = standing.beneath.map(\.underlying).joined(separator: "\n")
                readied = standing.readied
            }
        }
    }

    extension Census.Standing {
        public init?(_ record: Record) {
            func reasons(_ text: String) -> [Census.Readiness.Reason]? {
                try? JSON.parse(text).array?.map { row throws(JSON.Error) in try Census.Readiness.Reason(json: row) }
            }
            guard let state = State(rawValue: record.state), let failed = reasons(record.failed), let waiting = reasons(record.waiting) else { return nil }
            self.init(
                repository: .init(record.repository),
                head: Git.Object.ID(rawValue: record.head),
                state: state,
                failed: failed,
                waiting: waiting,
                beneath: record.beneath.split(separator: "\n").map { .init(String($0)) },
                readied: record.readied
            )
        }
    }

    extension Census.Standing.Record {
        public static func of(_ repositories: [String]) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.in(repositories) }
        }

        public static func upsertion(_ rows: [Self]) -> SQL::SQL.Insert<Self, ()> {
            Self.insert(
                values: { rows },
                existing: { $0.repository },
                where: { _ in return [] },
                doUpdate: { row, excluded in
                    row.head = excluded.head
                    row.state = excluded.state
                    row.failed = excluded.failed
                    row.waiting = excluded.waiting
                    row.beneath = excluded.beneath
                    row.readied = excluded.readied
                },
                where: { _, _ in return [] }
            )
        }

        public static var readiness: some SQL::SQL.Statement<(String, Time.Instant?)> {
            Self.select { ($0.repository, $0.readied) }
        }
    }
#endif
