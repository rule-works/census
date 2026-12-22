#if Store
    import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Standard_Library_Extensions

    extension Census.Query {
        public struct Storing<Row: SQL::SQL.Table & Sendable>: Sendable where Row.QueryOutput == Row {
            public let rows: [Row]

            public init(_ rows: [Row]) {
                self.rows = rows
            }
        }
    }

    extension Census.Query.Storing: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) {
            try rows.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.Error) in
                try Census.Query.Proceeding().run(connection)
                try Row.insertion(Swift.Array(chunk)).execute(connection)
            }
        }
    }
#endif
