#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        public struct Signalling: Sendable {
            public let kind: Census.Check.Kind

            public init(_ kind: Census.Check.Kind) {
                self.kind = kind
            }
        }
    }

    extension Census.Query.Signalling: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) {
            try Census.Signal.Record.removal(kind: kind.rawValue).execute(connection)
            try Census.Signal.Record.derivation(kind: kind.rawValue).execute(connection)
        }
    }
#endif
