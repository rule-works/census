#if Store
    public import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Tagged

    extension Census.Query {
        public struct Sites: Sendable {
            public let repository: Census.Repository.ID
            public let tool: Census.Lint.Tool?
            public let rule: Swift.String?
            public let limit: Cardinal
            public let after: Cardinal

            public init(repository: Census.Repository.ID, tool: Census.Lint.Tool?, rule: Swift.String?, limit: Cardinal, after: Cardinal) {
                self.repository = repository
                self.tool = tool
                self.rule = rule
                self.limit = Swift.min(limit, Census.Lint.Sites.most)
                self.after = after
            }
        }
    }

    extension Census.Query.Sites: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Lint.Sites {
            let key = repository.underlying.lowercased()
            let asked = Census.Lint.Site.Record.of(repository: key, tool: tool?.rawValue, rule: rule)
            let sites = try asked.ordered()
                .limit(Swift.Int(clamping: limit))
                .offset(Swift.Int(clamping: after))
                .fetch.all(connection)
                .compactMap(Census.Lint.Site.init)
            let total = try asked.fetch.count(connection)
            let newest = try asked.newest().fetch.one(connection)
            let kept = try Census.Lint.Sites.Kept.statement(repository: key, tool: tool?.rawValue, rule: rule)
                .fetch.all(connection, maximum: Census.Bound.run)
                .compactMap(Census.Lint.Sites.Kept.init)
            let shown = Swift.Int(clamping: after) + sites.count
            return Census.Lint.Sites(
                repository: repository,
                head: newest.flatMap { Git.Object.ID(rawValue: $0.head) },
                at: newest?.at,
                kept: kept,
                sites: sites,
                left: Cardinal(Swift.UInt(Swift.max(0, Swift.Int(clamping: total) - shown)))
            )
        }
    }
#endif
