#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Loosening {
        @Table("loosenings")
        @Mapped(Census.Loosening.self)
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            @Convert(Census.Repository.ID.lowercased) public let repository: String
            public let commit: String
            public let file: String
            @Convert(Census.Stored.cardinal) public let line: Int
            public let kind: String
            public let test: String
            public let named: Bool
            public let run: String
            public let at: Time.Instant
        }
    }

    extension Census.Loosening.Record {
        public static func upsertion(_ rows: [Self]) -> SQL::SQL.Insert<Self, ()> {
            Self.insert(
                values: { rows },
                existing: { ($0.repository, $0.commit, $0.file, $0.line, $0.kind) },
                where: { _ in return [] },
                doUpdate: { row, excluded in
                    row.test = excluded.test
                    row.named = excluded.named
                    row.run = excluded.run
                    row.at = excluded.at
                },
                where: { row, excluded in row.at.gt(excluded.at) }
            )
        }

        public static func newest(of repository: String?) -> SQL::SQL.SelectOf<Self> {
            var found = Self.where { _ in true }
            if let repository { found = found.where { $0.repository.eq(repository) } }
            return found.order { ($0.at.desc(), $0.repository, $0.commit, $0.file, $0.line, $0.kind) }
        }
    }
#endif

#if SQL
    extension Census.Loosening.Record {
        public static func removal(before horizon: Time.Instant) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.at.lt(horizon) }.delete()
        }
    }
#endif
