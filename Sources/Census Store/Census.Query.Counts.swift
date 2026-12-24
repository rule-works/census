#if Store
    public import GitHub_API
    import Product_Macro
    public import Tagged
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        @Memberwise
        public struct Counts: Sendable {
            public let repository: Census.Repository.ID?
            public let tool: Census.Lint.Tool?
            public let rule: Swift.String?
            @Default(Swift.Set<GitHub.API.Repository.Visibility>.every) public let visibilities: Swift.Set<GitHub.API.Repository.Visibility>
            @Default(false) public let isCurrent: Swift.Bool
        }
    }

    extension Census.Query.Counts: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Lint.Count] {
            let visibilities = visibilities
            let run = isCurrent ? try Census.Query.Current.run(on: connection) : nil
            let name = repository?.underlying.lowercased()
            let rows = try Census.Lint.Count.Record.all
                .where { if let name { $0.repository.eq(name) } }
                .where { if let rule { $0.rule.eq(rule) } }
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                .fetch.all(connection, maximum: Census.Bound.fleet)
            return
                rows
                .compactMap(Census.read)
                .filter { (tool == nil || $0.tool == tool) && (rule == nil || $0.rule == rule) }
                .sorted { first, second in
                    if first.repository != second.repository {
                        return first.repository.underlying.utf8.lexicographicallyPrecedes(second.repository.underlying.utf8)
                    }
                    if first.tool != second.tool { return first.tool.rawValue < second.tool.rawValue }
                    if first.findings != second.findings { return first.findings > second.findings }
                    return first.rule.utf8.lexicographicallyPrecedes(second.rule.utf8)
                }
        }
    }
#endif
