#if Store
    public import Cardinal
    public import Census
    public import Census_Rules
    public import Census_SQL
    public import ISO_9075_3
    public import SQL
    import Standard_Library_Extensions

    extension Census.Query {
        public struct Linting: Sendable {
            public let rows: [Census.Lint.Record]

            public init(_ rows: [Census.Lint.Record]) {
                self.rows = rows
            }
        }
    }

    extension Census.Query.Linting: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Cardinal {
            var written: Cardinal = .zero
            try rows.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                written += try Census.Lint.Record.upsertion(Swift.Array(chunk)).changed(connection)
            }
            return written
        }
    }
#endif
