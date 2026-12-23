#if Store
    import Product_Macro
    public import Tagged
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        @Memberwise
        public struct Days: Sendable {
            public let repository: Census.Repository.ID
            public let kind: Census.Check.Kind?
        }
    }

    extension Census.Query.Days: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Result.Day] {
            try Census.Result.Day.Record.of(repository: repository.underlying.lowercased(), kind: kind?.rawValue)
                .fetch.all(connection, maximum: Census.Bound.run)
                .compactMap(Census.Result.Day.init)
        }
    }
#endif
