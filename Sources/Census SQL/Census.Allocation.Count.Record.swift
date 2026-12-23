#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Allocation.Count {
        @Table("allocationCounts")
        @Mapped(Census.Allocation.Count.self)
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            @Convert(Census.Repository.ID.lowercased) public let repository: String
            public let head: String
            public let target: String
            public let call: String
            @Convert(Census.Stored.cardinal) public let count: Int
            @Convert(Census.Stored.cardinal) public let expected: Int
            public let held: Bool
            public let run: String
            public let at: Time.Instant
        }
    }

    extension Census.Allocation.Count.Record {
        public static func of(_ repository: String) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.eq(repository) }
        }

        public static func removal(of repository: String) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.eq(repository) }.delete()
        }
    }

    extension Census.Allocation.Count.Record {
        public static func latest(of repository: String) -> some SQL::SQL.Statement<Time.Instant?> {
            Self.where { $0.repository.eq(repository) }.select { $0.at.max() }
        }
    }
#endif

#if SQL
    extension Census.Allocation.Count.Record {
        public static func later(than at: Time.Instant, in repositories: [String]) -> some SQL::SQL.Statement<String> {
            Self.where { $0.repository.in(repositories) && $0.at.gt(at) }.group { $0.repository }.select { $0.repository }
        }

        public static func removal(of repositories: [String]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.in(repositories) }.delete()
        }
    }
#endif
