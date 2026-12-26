#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_3
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Pruning: Sendable {
            public let oldest: Census.Run.ID

            public init(before oldest: Census.Run.ID) {
                self.oldest = oldest
            }
        }
    }

    extension Census.Query.Pruning: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Swift.Void {
            try Census.Catalogue.Record.removal(before: oldest).execute(connection)
            try Census.Finding.Found.all.before(oldest).delete().execute(connection)
            try Census.Finding.Stored.unfound.execute(connection)
            try Census.Height.Record.removal(before: oldest).execute(connection)
            try Census.Namesake.Stored.removal(before: oldest).execute(connection)
            try Census.Finding.Level.Record.removal(before: oldest).execute(connection)
            try Census.Run.Derived.removal(before: oldest).execute(connection)
        }
    }
#endif
