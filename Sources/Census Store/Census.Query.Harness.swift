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
        public struct Harness: Sendable {
            public let repository: Census.Repository.ID?
            public let tool: Swift.String?
            @Default(Swift.Set<GitHub.API.Repository.Visibility>.every) public let visibilities: Swift.Set<GitHub.API.Repository.Visibility>
        }
    }

    extension Census.Query.Harness: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Harness.Result] {
            let visibilities = visibilities
            return try Census.Harness.Result.Record.of(repository: repository?.underlying.lowercased(), tool: tool)
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                .fetch.all(connection, maximum: Census.Bound.run)
                .compactMap(Census.read)
        }
    }
#endif
