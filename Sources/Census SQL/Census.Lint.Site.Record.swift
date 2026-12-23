#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Lint.Site {
        @Table("lintSites")
        @Mapped(Census.Lint.Site.self)
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            @Convert(Census.Repository.ID.lowercased) public let repository: String
            public let head: String
            public let tool: String
            public let rule: String
            public let severity: String
            public let file: String
            @Convert(Census.Stored.cardinal) public let line: Int
            @Convert(Census.Stored.cardinal) public let column: Int
            public let message: String
            public let run: String
            public let at: Time.Instant
        }
    }

    extension Census.Lint.Site.Record {
        public static func removal(tool: String, repositories: [String]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.tool.eq(tool) && $0.repository.in(repositories) }.delete()
        }

        public static func removal(of repositories: [String]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.in(repositories) }.delete()
        }

        public static func of(repository: String, tool: String?, rule: String?) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.eq(repository) }
                .where { if let tool { $0.tool.eq(tool) } }
                .where { if let rule { $0.rule.eq(rule) } }
        }
    }

    extension SQL::SQL.Where where From == Census.Lint.Site.Record {
        public func ordered() -> SQL::SQL.SelectOf<Census.Lint.Site.Record> {
            self.order { ($0.tool, $0.rule, $0.severity, $0.file, $0.line, $0.column, $0.message) }
        }

        public func newest() -> SQL::SQL.SelectOf<Census.Lint.Site.Record> {
            self.order { ($0.at.desc(), $0.head) }.limit(1)
        }
    }
#endif
