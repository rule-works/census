#if Store
    import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Standard_Library_Extensions
    import Tagged

    extension Census.Query {
        public struct Standing: Sendable {
            public let reading: Census.Run.Reading

            public init(_ reading: Census.Run.Reading) {
                self.reading = reading
            }
        }
    }

    extension Census.Query.Standing: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Swift.Set<Swift.String> {
            let read = reading.revisions.map(\.revision).filter { !$0.dirty }
            if reading.apart { return Swift.Set(read.map { $0.repository.id.underlying.lowercased() }) }
            guard !read.isEmpty, let latest = try Census.Run.Record.latest.fetch.one(connection).flatMap({ $0 }) else { return [] }
            var apart: Swift.Set<Swift.String> = []
            let baselines = try Census.Query.Basing.baselines(of: Swift.Set(read.map { $0.repository.id.underlying.lowercased() }).sorted(), connection)
            let based = read.filter { baselines[$0.repository.id.underlying.lowercased()]?.contains($0.commit.description) ?? false }
            try based.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.Error) in
                let repositories = chunk.map { $0.repository.id.underlying.lowercased() }
                apart.formUnion(
                    try Census.Revision.Record.apart(of: repositories, in: Census.Run.ID(latest)).fetch.all(connection, maximum: Census.Bound.fleet)
                )
            }
            return apart
        }
    }
#endif
