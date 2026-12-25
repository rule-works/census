#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_3
    public import SQL
    public import Time

    extension Census.Query {
        public struct Indexed: Sendable {
            public init() {}
        }
    }

    extension Census.Query.Indexed: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Time.Instant? {
            try Census.RFC.Index.Record.latest.fetch.one(connection) ?? nil
        }
    }
#endif
