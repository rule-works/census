#if Store
    public import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Tagged

    extension Census.Query {
        public struct Cleaning: Sendable {
            public let count: Cardinal
            public let summaries: Swift.Int64
            public let history: Swift.Int64

            public init(keeping count: Cardinal, summaries: Swift.Int64, history: Swift.Int64) {
                self.count = count
                self.summaries = summaries
                self.history = history
            }
        }
    }

    extension Census.Query.Cleaning: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) {
            if let run = try Census.Run.Record.latest.fetch.one(connection).flatMap({ $0 }) {
                try Census.Query.Superseding(by: Census.Run.ID(run)).run(connection)
                try Census.Query.Trimming(keeping: count).run(connection)
            }
            if let newest = try Census.Sweep.Record.newest.fetch.one(connection).flatMap({ $0 }) {
                try Census.Query.Expiring(before: newest, summaries: summaries, history: history).run(connection)
            }
        }
    }
#endif
