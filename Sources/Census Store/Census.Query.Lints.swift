#if Store
    import Product_Macro
    public import Tagged
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        @Memberwise
        public struct Lints: Sendable {
            public let repository: Census.Repository.ID?
            public let tool: Census.Lint.Tool?
        }
    }

    extension Census.Query.Lints: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Lint] {
            try Census.Lint.Record.latest(repository: repository, tool: tool).fetch.all(connection, maximum: Census.Bound.fleet).compactMap(Census.Lint.init)
        }
    }
#endif
