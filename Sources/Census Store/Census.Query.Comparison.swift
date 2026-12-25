#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        public struct Comparison: Sendable {
            public let repository: Census.Repository.ID
            public let version: Swift.String?

            public init(of repository: Census.Repository.ID, version: Swift.String? = nil) {
                self.repository = repository
                self.version = version
            }
        }
    }

    extension Census.Query.Comparison: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Comparison? {
            let name = repository.underlying.lowercased()
            let parts = name.split(separator: "/", maxSplits: 1).map(Swift.String.init)
            guard
                parts.count == 2,
                let placement = try Census.Placement.Record.of(owner: parts[0], name: parts[1]).fetch.one(connection).flatMap(Census.Placement.init),
                let baseline = placement.statement.baseline(of: version ?? placement.statement.matches)
            else { return nil }
            let version = version ?? placement.statement.matches
            let baselines = placement.statement.baselines.map(\.commit.description)
            let former = placement.statement.former.map { $0.lowercased() }.filter { $0 != name }
            let names = [name] + former
            let before = try Census.Revision.Record.newest(of: names, at: baseline.description).fetch.one(connection).flatMap { $0 }
            var current: (Swift.Int, Swift.String)?
            if let run = try Census.Run.Record.latest.fetch.one(connection).flatMap({ $0 }) {
                current = try Census.Revision.Record.current(of: name, in: Census.Run.ID(run)).fetch.one(connection)
            }
            let measures = try Census.Comparison.Row.Record
                .of(name, formerly: former, baseline: baseline.description, outside: baselines, revisions: (before: before, after: current.flatMap { baselines.contains($0.1) ? nil : $0.0 }))
                .fetch.all(connection, maximum: Census.Bound.run)
            let based = try Census.Comparison.Result.of(names, at: baseline.description).fetch.all(connection, maximum: Census.Bound.run)
            let swept = try Census.Result.Swept.of(repository: name, kind: nil, newest: 1, outside: baselines).fetch.all(connection, maximum: Census.Bound.run)
            return Census.Comparison(
                repository: .init(name),
                version: version,
                baseline: baseline,
                head: current.flatMap { Git.Object.ID(rawValue: $0.1) },
                baselines: placement.statement.baselines,
                before: based.compactMap { Census.Result($0) },
                after: swept.compactMap { Census.Result($0) },
                measures: measures.compactMap(Census.read).map { version == placement.statement.matches ? $0 : $0.unjudged }
            )
        }
    }
#endif
