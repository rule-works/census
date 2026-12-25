#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_3
    public import SQL
    import Standard_Library_Extensions

    extension Census.Query {
        public struct Stood: Sendable {
            public let repositories: [Swift.String]

            public init(of repositories: [Swift.String]) {
                self.repositories = repositories
            }
        }
    }

    extension Census.Query.Stood: SQL::SQL.Transaction {
        public func run(
            _ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable
        ) throws(ISO.`9075`.`3`.Error) -> [Swift.String: Census.Standing] {
            var found: [Swift.String: Census.Standing] = [:]
            try repositories.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                for row in try Census.Standing.Record.of(Swift.Array(chunk)).fetch.all(connection, maximum: Census.Bound.fleet) {
                    if let standing = Census.Standing(row) { found[row.repository] = standing }
                }
            }
            return found
        }
    }
#endif
