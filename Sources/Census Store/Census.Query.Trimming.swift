#if Store
    public import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Tagged

    extension Census.Query {
        public struct Trimming: Sendable {
            public let count: Cardinal

            public init(keeping count: Cardinal) {
                self.count = count
            }
        }
    }

    extension Census.Query.Trimming: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) {
            try Census.Query.Proceeding().run(connection)
            guard let oldest = try Census.Run.Record.oldest(ofNewest: count).fetch.one(connection) else { return }
            try Census.Query.Pruning(before: Census.Run.ID(oldest)).run(connection)
            try Census.Query.Proceeding().run(connection)
            try Census.Run.Record.removal(before: Census.Run.ID(oldest)).execute(connection)
        }
    }
#endif
