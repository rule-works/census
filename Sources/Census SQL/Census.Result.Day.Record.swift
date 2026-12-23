#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Result.Day {
        @Table("resultDays")
        @Mapped(Census.Result.Day.self)
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            @Convert(Census.Repository.ID.lowercased) public let repository: String
            public let kind: String
            @Convert(Census.Stored.day) public let day: Int
            @Convert(Census.Stored.cardinal) public let sweeps: Int
            @Convert(Census.Stored.cardinal) public let green: Int
            @Convert(Census.Stored.cardinal) public let red: Int
            @Convert(Census.Stored.cardinalIfAny)
            @Column("medianTestSeconds")
            public let median: Int?
            @Convert(Census.Stored.cardinalIfAny)
            @Column("longestTestSeconds")
            public let longest: Int?
        }
    }

    extension Census.Result.Day.Record {
        public static func of(repository: String) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.eq(repository) }
        }

        public static func of(repository: String, kind: String?) -> SQL::SQL.SelectOf<Self> {
            Self.where {
                if let kind { $0.repository.eq(repository) && $0.kind.eq(kind) } else { $0.repository.eq(repository) }
            }
            .order { ($0.day.desc(), $0.kind) }
        }

        public static func removal(before day: Census.Result.Day.Number) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.day.lt(day.underlying) }.delete()
        }
    }
#endif
