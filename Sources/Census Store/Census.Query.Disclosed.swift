#if Store
    public import Census
    public import GitHub_API
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Census_Rules
    import Census_SQL

    extension Census.Query {
        public struct Disclosed: Sendable {
            public let names: [Swift.String]
            public let visibilities: Swift.Set<GitHub.API.Repository.Visibility>

            public init(_ names: [Swift.String], showing visibilities: Swift.Set<GitHub.API.Repository.Visibility>) {
                self.names = names
                self.visibilities = visibilities
            }
        }
    }

    extension Census.Query.Disclosed: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Swift.String] {
            guard !names.isEmpty else { return [] }
            let asked = names.map { $0.lowercased() }
            let listed = visibilities.map(\.rawValue).sorted()
            return try Census.Placement.Record
                .where { $0.slug.in(asked) && $0.visibility.in(listed) }
                .select { $0.slug }
                .fetch.all(connection, maximum: Census.Bound.fleet)
        }
    }
#endif
