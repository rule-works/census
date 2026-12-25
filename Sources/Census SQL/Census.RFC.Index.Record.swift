#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Time

    extension Census.RFC.Index {
        @Table("documentIndexes")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let name: String
            public let at: Time.Instant

            public init(at: Time.Instant) {
                name = Self.held
                self.at = at
            }
        }
    }

    extension Census.RFC.Index.Record {
        static let held = "rfc"

        public static var latest: some SQL::SQL.Statement<Time.Instant?> {
            Self.where { $0.name.eq(held) }.select { $0.at.max() }
        }

        public static func upsertion(_ row: Self) -> SQL::SQL.Insert<Self, ()> {
            Self.insert(
                values: { [row] },
                existing: { $0.name },
                where: { _ in return [] },
                doUpdate: { row, excluded in row.at = excluded.at }
            )
        }
    }
#endif
