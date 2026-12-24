#if Rules
    import Cardinal
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Standard_Library_Extensions
    public import Tagged

    extension Census.Query {
        public struct Risen: Sendable {
            public let repositories: [Census.Repository.ID]

            public init(in repositories: [Census.Repository.ID]) {
                self.repositories = repositories
            }
        }
    }

    extension Census.Query.Risen: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Finding] {
            guard let run = try Census.Query.Latest().run(connection) else { return [] }
            let stored = try Census.Finding.Stored.of(run, rules: Census.Rule.ratchets).fetch.all(connection, maximum: Census.Bound.run).compactMap(Census.Finding.init)
            guard !stored.isEmpty else { return [] }
            var zeros: Swift.Set<Census.Rule.Zero> = []
            try repositories.map { $0.underlying.lowercased() }.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.Error) in
                zeros.formUnion(try Census.Rule.Zero.of(Swift.Array(chunk)).fetch.all(connection, maximum: Census.Bound.run))
            }
            let judged = try Census.Query.Judged(stored).run(connection)
            return Census.Rule.ordered(
                judged.findings.filter { finding in
                    !finding.isJudged && !finding.isForkCopy && zeros.contains(.init(repository: finding.repository.underlying.lowercased(), rule: finding.rule))
                }
            )
        }
    }
#endif
