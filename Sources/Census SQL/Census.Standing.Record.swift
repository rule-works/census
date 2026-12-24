#if SQL
    public import Census
    import Git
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
                failed = standing.failed.map(\.rawValue).joined(separator: "\n")
                waiting = standing.waiting.map(\.rawValue).joined(separator: "\n")
                beneath = standing.beneath.map(\.underlying).joined(separator: "\n")
                readied = standing.readied
            }
        }
    }

    extension Census.Standing.Record {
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
