#if Store
    public import GitHub_API
    import Product_Macro
    public import Tagged
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        @Memberwise
        public struct Lints: Sendable {
            public let repository: Census.Repository.ID?
            public let tool: Census.Lint.Tool?
            @Default(Swift.Set<GitHub.API.Repository.Visibility>.every) public let visibilities: Swift.Set<GitHub.API.Repository.Visibility>
            @Default(false) public let isCurrent: Swift.Bool
        }
    }

    extension Census.Query.Lints: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Lint] {
            let visibilities = visibilities
            let run = isCurrent ? try Census.Query.Current.run(on: connection) : nil
            return try Census.Lint.Record.latest(repository: repository, tool: tool)
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                .fetch.all(connection, maximum: Census.Bound.fleet)
                .compactMap(Census.read)
        }
    }
#endif
