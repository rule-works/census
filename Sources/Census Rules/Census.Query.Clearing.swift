#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_3
    public import SQL

    extension Census.Query {
        public struct Clearing: Sendable {
            public init() {}
        }
    }

    extension Census.Query.Clearing: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Swift.Void {
            try Census.Catalogue.Record.removal.execute(connection)
            try Census.Finding.Found.delete().execute(connection)
            try Census.Finding.Stored.unfound.execute(connection)
            try Census.Height.Record.removal.execute(connection)
            try Census.Namesake.Stored.removal.execute(connection)
            try Census.Finding.Level.Record.removal.execute(connection)
            try Census.Run.Derived.removal.execute(connection)
        }
    }
#endif
