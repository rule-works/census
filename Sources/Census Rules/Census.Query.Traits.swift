#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Traits: Sendable {
            public let run: Census.Run.ID

            public init(of run: Census.Run.ID) {
                self.run = run
            }
        }
    }

    extension Census.Query.Traits: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Traits {
            .init(
                dependencies: try Census.Traits.dependencies(of: run).fetch.all(connection, maximum: Census.Bound.run),
                requirements: try Census.Traits.requirements(of: run).fetch.all(connection, maximum: Census.Bound.run),
                targets: try Census.Traits.targets(of: run).fetch.all(connection, maximum: Census.Bound.run),
                products: try Census.Traits.products(of: run).fetch.all(connection, maximum: Census.Bound.run),
                traits: try Census.Traits.traits(of: run).fetch.all(connection, maximum: Census.Bound.run),
                exports: try Census.Traits.exports(of: run).fetch.all(connection, maximum: Census.Bound.run),
                conditioned: try Census.Traits.conditioned(of: run).fetch.all(connection, maximum: Census.Bound.run)
            )
        }
    }
#endif
