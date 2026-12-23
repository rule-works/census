#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Hidden.Entry {
        @Table("hiddenEntries")
        @Mapped(Census.Hidden.Entry.self)
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            @Convert(Census.Repository.ID.lowercased) public let repository: String
            public let head: String
            public let function: String
            @Convert(Census.Stored.joined(by: ",")) public let sources: String
            @Convert(Census.Stored.joined(by: "\n")) public let lines: String
            public let run: String
            public let at: Time.Instant
        }
    }

    extension Census.Hidden.Entry.Record {
        public static func of(_ repository: String) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.eq(repository) }
        }

        public static func removal(of repository: String) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.eq(repository) }.delete()
        }
    }
#endif

#if SQL
    extension Census.Hidden.Entry.Record {
        public static func later(than at: Time.Instant, in repositories: [String]) -> some SQL::SQL.Statement<String> {
            Self.where { $0.repository.in(repositories) && $0.at.gt(at) }.group { $0.repository }.select { $0.repository }
        }

        public static func removal(of repositories: [String]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.in(repositories) }.delete()
        }
    }
#endif
