#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_3
    import Product_Macro
    public import SQL

    extension Census.Query {
        @Memberwise
        public struct Tagged: Sendable {
            public let repository: Census.Repository.ID
            public let platform: Swift.String
        }
    }

    extension Census.Query.Tagged: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> [Census.Interface.Entry]? {
            guard try Census.Interface.Tag.Record.all.of([repository]).on(platform).fetch.exists(connection) else { return nil }
            return try Census.Interface.Tag.Entry.all.of(repository)
                .order(by: \.ordinal)
                .fetch.all(connection, maximum: Census.Bound.source)
                .map(Census.Interface.Entry.init)
        }
    }
#endif
