#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_3
    public import SQL

    extension Census.Query {
        public struct Growing: Sendable {
            public let growth: Census.Growth

            public let controls: Census.Controls

            public init(_ growth: Census.Growth, controls: Census.Controls = .made) {
                self.growth = growth
                self.controls = controls
            }
        }
    }

    extension Census.Query.Growing: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Census.Check {
            let counts = Census.Growth.Target.Record.all
            let own = counts.of(growth.repository)
            let rows = try counts.held(before: growth).fetch.all(connection, maximum: Census.Bound.run)
            var held: Census.Growth.Held?
            if let first = rows.first, let head = Git.Object.ID(rawValue: first.head) {
                held = .init(head: head, targets: rows.map(Census.Growth.Target.init))
                try own.before(first.at).delete().execute(connection)
            }
            let check = Census.Check(growth: growth, after: held, controls: controls)
            try own.at(growth.head).delete().execute(connection)
            try Census.Query.Inserting(growth.targets.map { Census.Growth.Target.Record($0, of: growth) }).run(connection)
            _ = try Census.Query.Checking([.init(check)]).run(connection)
            return check
        }
    }
#endif
