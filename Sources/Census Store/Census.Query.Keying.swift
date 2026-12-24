#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Standard_Library_Extensions

    extension Census.Query {
        public struct Keying: Sendable {
            public let measured: [Census.Measured]

            public init(_ measured: [Census.Measured]) {
                self.measured = measured
            }
        }
    }

    extension Census.Query.Keying: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) {
            var rows: [Swift.String: Census.Measured.Record] = [:]
            var order: [Swift.String] = []
            for row in measured.map(Census.Measured.Record.init) {
                let id = "\(row.repository)\u{0}\(row.kind)\u{0}\(row.key)"
                if rows.updateValue(row, forKey: id) == nil { order.append(id) }
            }
            try order.compactMap { rows[$0] }.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.Error) in
                try Census.Measured.Record.upsertion(Swift.Array(chunk)).execute(connection)
            }
            let repositories = Swift.Set(rows.values.map(\.repository)).sorted()
            try repositories.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.Error) in
                var held: [[Swift.String]: [Swift.String]] = [:]
                for (repository, kind, key) in try Census.Measured.Record.ages(of: Swift.Array(chunk)).fetch.all(connection, maximum: Census.Bound.fleet) {
                    held[[repository, kind], default: []].append(key)
                }
                let dropped = held.values.flatMap { $0.dropFirst(Census.Measured.kept) }
                if !dropped.isEmpty { try Census.Measured.Record.removal(of: dropped, in: Swift.Array(chunk)).execute(connection) }
            }
        }
    }
#endif
