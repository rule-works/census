#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_3
    import Product_Macro
    public import SQL
    public import Tagged

    extension Census.Query {
        @Memberwise
        public struct Succession: Sendable {
            public let run: Census.Run.ID
        }
    }

    extension Census.Query.Succession: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> [Census.Finding] {
            let packages = try Census.RFC.Named.packages(of: run).fetch.all(connection, maximum: Census.Bound.run)
            let named = Swift.Set(packages.flatMap { [Census.RFC](named: .init($0.package)) })
            let succession = try Census.Query.Successors(of: named).run(connection)
            return packages.compactMap { Census.Finding(of: .init($0.package), in: succession, answered: $0.answers) }
        }
    }
#endif
