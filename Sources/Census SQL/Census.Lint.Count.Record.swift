#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Lint.Count {
        @Table("lintRules")
        @Mapped(Census.Lint.Count.self)
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            @Convert(Census.Repository.ID.lowercased) public let repository: String
            public let head: String
            public let tool: String
            public let rule: String
            public let severity: String
            @Convert(Census.Stored.cardinal) public let findings: Int
            public let run: String
            public let at: Time.Instant
        }
    }

    extension Census.Lint.Count.Record {
        public static func removal(tool: String, repositories: [String]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.tool.eq(tool) && $0.repository.in(repositories) }.delete()
        }

        public static func removal(of repositories: [String]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.in(repositories) }.delete()
        }

        public static func of(repository: String) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.eq(repository) }
        }

        public static func of(rule: String) -> SQL::SQL.Where<Self> {
            Self.where { $0.rule.eq(rule) }
        }
    }
#endif
