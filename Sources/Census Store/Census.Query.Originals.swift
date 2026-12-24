#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    import GitHub_API
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        public struct Originals: Sendable {
            public init() {}
        }
    }

    extension Census.Query.Originals: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Original] {
            let forks = Census.Placement.Record.all.measurable()
            let placements = try forks.order { ($0.owner, $0.name.lower()) }.fetch.all(connection, maximum: Census.Bound.fleet).compactMap(Census.Placement.init)
            var measured: [Swift.String: [Census.Comparison.Result]] = [:]
            for result in try Census.Comparison.Result.all.at(forks).fetch.all(connection, maximum: Census.Bound.run) { measured[result.head, default: []].append(result) }
            return placements.compactMap { placement in
                guard let baseline = placement.statement.baseline else { return nil }
                let names = Swift.Set(([placement.repository.description] + placement.statement.former).map { $0.lowercased() })
                return Census.Original(
                    repository: .init(placement.repository.description),
                    baseline: baseline,
                    platforms: placement.statement.platforms,
                    measured: (measured[baseline.description] ?? []).filter { names.contains($0.repository) }.compactMap { Census.Result($0) }
                )
            }
        }
    }
#endif
