#if Store
    import Tagged
    public import Time
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        public struct Expiring: Sendable {
            public let newest: Time.Instant
            public let summaries: Swift.Int64
            public let history: Swift.Int64

            public init(before newest: Time.Instant, summaries: Swift.Int64, history: Swift.Int64) {
                self.newest = newest
                self.summaries = summaries
                self.history = history
            }
        }
    }

    extension Census.Query.Expiring: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) {
            let summaries = Time.Instant(secondsSinceUnixEpoch: newest.seconds - self.summaries * 86_400)
            try Census.Result.Day.Record.removal(before: Census.Result.Day.day(summaries.seconds)).execute(connection)
            let horizon = Time.Instant(secondsSinceUnixEpoch: newest.seconds - history * 86_400)
            try Census.Check.Record.removal(before: horizon).execute(connection)
            try Census.Lint.Record.removal(before: horizon).execute(connection)
            try Census.Loosening.Record.removal(before: horizon).execute(connection)
            try Census.Check.Request.Record.removal(before: horizon).execute(connection)
            try Census.Sweep.Plan.Record.removal(before: horizon).execute(connection)
            try Census.Sweep.Plan.Part.Record.unplanned.execute(connection)
            try Census.Sweep.Plan.Part.Repository.unplanned.execute(connection)
        }
    }
#endif
