#if Store
    public import Census
    public import Census_SQL
    public import Census_Rules
    public import ISO_9075_Call_Level_Interface
    import SQL

    extension Census.Query {
        public struct Departures: Sendable {
            public var rows: [Swift.String: Census.Placement.Departure]

            public init(_ rows: [Census.Placement.Departure]) {
                self.rows = Swift.Dictionary(
                    rows.map { (Census.Query.Inventory.key(Census.Placement.Record($0)), $0) },
                    uniquingKeysWith: { _, last in last }
                )
            }
        }
    }

    extension Census.Query.Departures {
        public static func held(
            _ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable
        ) throws(ISO.`9075`.Error) -> Self {
            .init(try Census.Placement.Departure.fetch.all(connection, maximum: Census.Bound.fleet))
        }

        public mutating func `return`(_ key: Swift.String) -> Census.Placement.Record? {
            rows.removeValue(forKey: key).map(Census.Placement.Record.init)
        }
    }

    extension Census.Query.Departures {
        public var unreadable: [Swift.String] {
            rows.values.filter { Census.Placement(Census.Placement.Record($0)) == nil }.map { "\($0.owner)/\($0.name)" }.sorted()
        }
    }

    extension Census.Query.Departures {
        public func run(
            _ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable,
            replacing before: Self
        ) throws(ISO.`9075`.Error) {
            guard rows != before.rows else { return }
            try Census.Query.Proceeding().run(connection)
            try Census.Placement.Departure.removal.execute(connection)
            try Census.Query.Storing(rows.keys.sorted().compactMap { rows[$0] }).run(connection)
        }
    }
#endif
