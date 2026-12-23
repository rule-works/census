#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        public struct Resetting: Sendable {
            public let interface: Census.Interface
            public let entries: [Census.Interface.Entry]

            public init(_ interface: Census.Interface, since entries: [Census.Interface.Entry]) {
                self.interface = interface
                self.entries = entries
            }
        }
    }

    extension Census.Query.Resetting: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) {
            try Census.Interface.Shift.Record.all.of(interface.repository).delete().execute(connection)
            let shifts = interface.shifts(since: entries).map { Census.Interface.Shift.Record($0, of: interface.repository, at: interface.at) }
            try Census.Query.Inserting(shifts).run(connection)
        }
    }
#endif
