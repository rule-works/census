#if Store
    public import Census
    public import GitHub_API
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Census_Rules
    import Census_SQL
    import Tagged

    extension Census.Query {
        public struct Conceals: Sendable {
            public let repository: Census.Repository.ID
            public let visibilities: Swift.Set<GitHub.API.Repository.Visibility>

            public init(_ repository: Census.Repository.ID, showing visibilities: Swift.Set<GitHub.API.Repository.Visibility>) {
                self.repository = repository
                self.visibilities = visibilities
            }
        }
    }

    extension Census.Query.Conceals: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Swift.Bool {
            guard !visibilities.isEvery else { return false }
            let parts = repository.underlying.lowercased().split(separator: "/", maxSplits: 1).map(Swift.String.init)
            guard parts.count == 2 else { return false }
            let placed = Census.Placement.Record.of(owner: parts[0], name: parts[1])
            let listed = visibilities.map(\.rawValue).sorted()
            if try placed.where({ $0.visibility.in(listed) }).fetch.exists(connection) { return false }
            if try placed.fetch.exists(connection) { return true }
            guard !visibilities.contains(.private) else { return false }
            let name = repository.underlying.lowercased()
            return try Census.Revision.Record.where { $0.repository.lower().eq(name) }.fetch.exists(connection)
        }
    }
#endif
