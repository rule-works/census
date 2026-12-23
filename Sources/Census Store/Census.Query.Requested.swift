#if Store
    public import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        public struct Requested: Sendable {
            public let requests: Census.Requests

            public init(_ requests: Census.Requests) {
                self.requests = requests
            }
        }
    }

    extension Census.Query.Requested: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Cardinal {
            let held = Census.Allocation.Growth.Record.all.of(requests.repository.underlying.lowercased()).requests()
            guard try !held.later(than: requests.at).fetch.exists(connection) else { return 0 }
            try held.delete().execute(connection)
            let rows =
                requests.measured.map(Census.Allocation.Growth.Record.init)
                + requests.unmade.map { Census.Allocation.Growth.Record(unsized: $0, budget: requests.budget) }
            try Census.Query.Storing(rows).run(connection)
            return Cardinal(UInt(rows.count))
        }
    }
#endif
