#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Namesakes: Sendable {
            public let run: Census.Run.ID

            public init(of run: Census.Run.ID) {
                self.run = run
            }
        }
    }

    extension Census.Query.Namesakes: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Namesake] {
            var records: [Census.Namesake.Record] = []
            if try Census.Query.Derived(run).run(connection) {
                records = try Census.Namesake.Stored.of(run).fetch.all(connection, maximum: Census.Bound.run).map(\.record)
            }
            if records.isEmpty { records = try Census.Namesake.statement(of: run).fetch.all(connection, maximum: Census.Bound.run) }
            return Census.Namesake.ordered(records.compactMap(Census.Namesake.init))
        }
    }
#endif
