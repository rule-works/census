#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Check.Request.Record {
        public static var chronological: SQL::SQL.SelectOf<Self> { Self.order(by: \.at) }
    }

    extension Census.Check.Request {
        @Table("checkRequests")
        @Mapped(Census.Check.Request.self)
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            @Convert(Census.Repository.ID.lowercased) public let repository: String
            public let head: String
            public let kind: String
            public let at: Time.Instant
        }
    }
#endif

#if SQL
    extension Census.Check.Request.Record {
        public static func removal(of row: Self) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.eq(row.repository) && $0.head.eq(row.head) && $0.kind.eq(row.kind) }.delete()
        }

        public static func removal(before horizon: Time.Instant) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.at.lt(horizon) }.delete()
        }
    }
#endif
