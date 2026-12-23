#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Depths: Sendable {
            public let run: Census.Run.ID

            public init(of run: Census.Run.ID) {
                self.run = run
            }
        }
    }

    extension Census.Query.Depths: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Package.ID: Swift.Int] {
            let rows = try Census.Catalogue.Record.depths(of: run).fetch.all(connection, maximum: Census.Bound.run)
            var depths: [Census.Package.ID: Swift.Int] = [:]
            depths.reserveCapacity(rows.count)
            for (repository, depth) in rows {
                depths[Census.Package.ID(repository)] = depth
            }
            for row in try Census.Height.Record.of(run).fetch.all(connection, maximum: Census.Bound.run) { depths[Census.Package.ID(row.package)] = row.height }
            return depths
        }
    }
#endif
