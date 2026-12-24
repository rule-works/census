#if Store
    public import Census
    public import GitHub_API
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Census_Rules
    import Census_SQL
    import Tagged

    extension Census.Query {
        public struct Concealed: Sendable {
            public let visibilities: Swift.Set<GitHub.API.Repository.Visibility>

            public init(showing visibilities: Swift.Set<GitHub.API.Repository.Visibility>) {
                self.visibilities = visibilities
            }
        }
    }

    extension Census.Query.Concealed: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Swift.String] {
            guard !visibilities.isEvery else { return [] }
            let others = Swift.Set<GitHub.API.Repository.Visibility>.every.subtracting(visibilities)
            var hidden = try Census.Placement.Record.slugs(of: others).fetch.all(connection, maximum: Census.Bound.fleet)
            guard !visibilities.contains(.private) else { return hidden }
            hidden += try Census.Revision.Record
                .where { !$0.repository.lower().in(Census.Placement.Record.slugs(of: .every)) }
                .group { $0.repository.lower() }
                .select { $0.repository.lower() }
                .fetch.all(connection, maximum: Census.Bound.fleet)
            return hidden
        }
    }
#endif
