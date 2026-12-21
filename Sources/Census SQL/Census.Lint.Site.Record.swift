#if SQL
    import Cardinal
    public import Census
    import Git
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Lint.Site {
        @Table("lintSites")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let head: String
            public let tool: String
            public let rule: String
            public let severity: String
            public let file: String
            public let line: Int
            public let column: Int
            public let message: String
            public let run: String
            public let at: Time.Instant

            public init(_ site: Census.Lint.Site) {
                repository = site.repository.underlying.lowercased()
                head = site.head.rawValue
                tool = site.tool.rawValue
                rule = site.rule
                severity = site.severity.rawValue
                file = site.file.description
                line = Int(clamping: site.line)
                column = Int(clamping: site.column)
                message = site.message
                run = site.run
                at = site.at
            }
        }
    }

    extension Census.Lint.Site {
        public init?(_ record: Record) {
            guard
                let head = Git.Object.ID(rawValue: record.head),
                let tool = Census.Lint.Tool(rawValue: record.tool),
                let severity = Census.Lint.Severity(rawValue: record.severity),
                let line = UInt(exactly: record.line),
                let column = UInt(exactly: record.column),
                let file = Git.Path(rawValue: record.file)
            else { return nil }
            self.init(
                repository: .init(record.repository),
                head: head,
                tool: tool,
                rule: record.rule,
                severity: severity,
                file: file,
                line: Cardinal(line),
                column: Cardinal(column),
                message: record.message,
                run: record.run,
                at: record.at
            )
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
