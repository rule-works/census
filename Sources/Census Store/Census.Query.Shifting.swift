#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    import Product_Macro
    public import SQL
    public import Tagged
    import Time

    extension Census.Query {
        @Memberwise
        public struct Shifting: Sendable {
            public let repository: Census.Repository.ID
        }
    }

    extension Census.Query.Shifting {
        public static let period: Int64 = 14 * 86_400
    }

    extension Census.Query.Shifting: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Interface.Change]? {
            guard let held = try Census.Interface.Record.of(repository.underlying.lowercased()).fetch.one(connection) else { return nil }
            let net = try Census.Interface.Shift.Record.all.of(repository)
                .since(held.at.advanced(by: .seconds(-Self.period)))
                .net()
                .fetch.all(connection, maximum: Census.Bound.source)
            return Census.Interface.Change.all(in: net.map(Census.Interface.Shift.init))
        }
    }
#endif
