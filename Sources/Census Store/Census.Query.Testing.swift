#if Store
    public import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Tagged
    import Time

    extension Census.Query {
        public struct Testing: Sendable {
            public let testing: Census.Testing

            public init(_ testing: Census.Testing) {
                self.testing = testing
            }
        }
    }

    extension Census.Query.Testing {
        static let kept: Swift.Duration = .seconds(90 * 86_400)
    }

    extension Census.Query.Testing: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Cardinal {
            let rows = testing.counts.map { Census.Testing.Count.Record($0, of: testing) }
            guard let held = rows.first else { return 0 }
            let counts = Census.Testing.Count.Record.of(held.repository)
            let head = counts.at(held.head)
            guard try head.after(testing.at).fetch.count(connection) == 0 else { return 0 }
            try head.delete().execute(connection)
            try counts.before(testing.at.advanced(by: .zero - Self.kept)).delete().execute(connection)
            try Census.Query.Inserting(rows).run(connection)
            guard try counts.after(testing.at).fetch.count(connection) == 0 else { return 0 }
            try Census.Testing.Body.Record.of(held.repository).delete().execute(connection)
            try Census.Query.Inserting(testing.bodies.map { Census.Testing.Body.Record($0, of: testing.repository) }).run(connection)
            return Cardinal(Swift.UInt(testing.bodies.count))
        }
    }
#endif
