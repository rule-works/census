#if Store
    public import Cardinal
    public import Census
    public import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Census_Rules
    import Time

    extension Census.Query {
        public struct Requesting: Sendable {
            public let rows: [Census.Check.Request.Record]

            public init(_ rows: [Census.Check.Request.Record]) {
                self.rows = rows
            }
        }
    }

    extension Census.Query.Requesting: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Cardinal {
            var held: [Swift.String: Time.Instant] = [:]
            for row in try Census.Check.Request.Record.fetch.all(connection, maximum: Census.Bound.fleet) { held["\(row.repository)\u{0}\(row.head)\u{0}\(row.kind)"] = row.at }
            var new: [Census.Check.Request.Record] = []
            for row in rows {
                let key = "\(row.repository)\u{0}\(row.head)\u{0}\(row.kind)"
                if let earlier = held[key] {
                    guard earlier < row.at else { continue }
                    try Census.Check.Request.Record.removal(of: row).execute(connection)
                    new.removeAll { $0.repository == row.repository && $0.head == row.head && $0.kind == row.kind }
                }
                held[key] = row.at
                new.append(row)
            }
            try Census.Query.Storing(new).run(connection)
            return Cardinal(Swift.UInt(new.count))
        }
    }
#endif
