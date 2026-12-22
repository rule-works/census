#if Store
    public import Cardinal
    public import Census
    public import Census_Rules
    public import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Standard_Library_Extensions

    extension Census.Query {
        public struct Checking: Sendable {
            public let rows: [Census.Check.Record]

            public init(_ rows: [Census.Check.Record]) {
                self.rows = rows
            }
        }
    }

    extension Census.Query.Checking: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Cardinal {
            var written: Cardinal = .zero
            try rows.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.Error) in
                written += try Census.Check.Record.upsertion(Swift.Array(chunk)).changed(connection)
            }
            return written
        }
    }
#endif
