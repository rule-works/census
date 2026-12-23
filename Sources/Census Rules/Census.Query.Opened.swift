#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        public struct Opened: Sendable {
            public init() {}
        }
    }

    extension Census.Query.Opened: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Swift.Set<Swift.String> {
            Swift.Set(try Census.Exception.Issue.Record.opened.fetch.all(connection, maximum: Census.Bound.fleet))
        }
    }
#endif
