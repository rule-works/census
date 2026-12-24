#if Store
    public import GitHub_API
    public import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    import Product_Macro
    public import SQL
    import Tagged

    extension Census.Query {
        @Memberwise
        public struct Loosenings: Sendable {
            public let repository: Census.Repository.ID?
            public let limit: Cardinal
            @Default(Swift.Set<GitHub.API.Repository.Visibility>.every) public let visibilities: Swift.Set<GitHub.API.Repository.Visibility>
        }
    }

    extension Census.Query.Loosenings: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Loosening] {
            let visibilities = visibilities
            return try Census.Loosening.Record.newest(of: repository?.underlying.lowercased())
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                .limit(Swift.Int(clamping: limit))
                .fetch.all(connection)
                .compactMap(Census.read)
        }
    }
#endif
