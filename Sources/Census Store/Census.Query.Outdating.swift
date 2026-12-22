#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        public struct Outdating: Sendable {
            public let repository: Census.Repository.ID

            public init(_ repository: Census.Repository.ID) {
                self.repository = repository
            }
        }
    }

    extension Census.Query.Outdating: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) {
            try Census.Revision.Record.outdating(repository.underlying).execute(connection)
            try Census.Rule.Zero.removal(of: repository.underlying).execute(connection)
        }
    }
#endif
