#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Harness.Result {
        @Table("harnessResults")
        @Mapped(Census.Harness.Result.self)
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            @Convert(Census.Repository.ID.lowercased) public let repository: String
            public let head: String
            public let tool: String
            public let verdict: String
            public let reason: String
            @Convert(Census.Stored.cardinal) public let before: Int
            @Convert(Census.Stored.cardinal) public let after: Int
            public let run: String
            public let at: Time.Instant
        }
    }

    extension Census.Harness.Result.Record {
        public static func of(repository: String?, tool: String?) -> SQL::SQL.SelectOf<Self> {
            var found = Self.where { _ in true }
            if let repository { found = found.where { $0.repository.eq(repository) } }
            if let tool { found = found.where { $0.tool.eq(tool) } }
            return found.order { ($0.repository, $0.tool) }
        }

        public static func upsertion(_ rows: [Self]) -> SQL::SQL.Insert<Self, ()> {
            Self.insert(
                values: { rows },
                existing: { ($0.repository, $0.tool) },
                where: { _ in return [] },
                doUpdate: { row, excluded in
                    row.head = excluded.head
                    row.verdict = excluded.verdict
                    row.reason = excluded.reason
                    row.before = excluded.before
                    row.after = excluded.after
                    row.run = excluded.run
                    row.at = excluded.at
                },
                where: { row, excluded in row.at.lte(excluded.at) }
            )
        }
    }
#endif
