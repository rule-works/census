#if Store
    import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_3
    public import SQL
    import Standard_Library_Extensions

    extension Census.Query {
        public struct Basing: Sendable {
            public let sweep: Census.Sweep

            public init(_ sweep: Census.Sweep) {
                self.sweep = sweep
            }
        }
    }

    extension Census.Query.Basing {
        static func baselines(
            of repositories: [Swift.String],
            _ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable
        ) throws(ISO.`9075`.`3`.Error) -> [Swift.String: [Swift.String]] {
            var baselines: [Swift.String: [Swift.String]] = [:]
            try repositories.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                for (repository, listed, commit, version) in try Census.Placement.Record.baselines(of: Swift.Array(chunk)).fetch.all(connection, maximum: Census.Bound.fleet) {
                    baselines[repository] = Census.Placement.Record.stated(listed, or: commit, of: version)?.map(\.commit.description)
                }
            }
            return baselines
        }
    }

    extension Census.Query.Basing: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Census.Sweep {
            let named = Swift.Set(sweep.repositories.map { $0.underlying.lowercased() }).sorted()
            let baselines = try Self.baselines(of: named, connection)
            func based(_ repository: Census.Repository.ID, _ head: Git.Object.ID) -> Swift.Bool {
                baselines[repository.underlying.lowercased()]?.contains(head.description) ?? false
            }
            let measured = sweep.filtered(by: based)
            var moved: Swift.Set<Swift.String> = []
            if !measured.repositories.isEmpty {
                try Census.Query.Proceeding().run(connection)
                let standing = Swift.Set(measured.repositories.map { $0.underlying.lowercased() }).sorted()
                let heads = standing.flatMap { baselines[$0] ?? [] }
                moved = Swift.Set(try Census.Check.Record.elsewhere(of: standing, than: heads).fetch.all(connection, maximum: Census.Bound.fleet))
                if let latest = try Census.Run.Record.latest.fetch.one(connection).flatMap({ $0 }) {
                    moved.formUnion(
                        try Census.Revision.Record.apart(of: standing, in: Census.Run.ID(latest)).fetch.all(connection, maximum: Census.Bound.fleet)
                    )
                }
                var results: [Swift.String: Census.Comparison.Result] = [:]
                for result in measured.results.map(Census.Comparison.Result.init) { results["\(result.repository) \(result.head)"] = result }
                let rows = results.keys.sorted().compactMap { results[$0] }
                try rows.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                    try Census.Comparison.Result.upsertion(Swift.Array(chunk)).execute(connection)
                }
            }
            let numbers =
                measured.lint.flatMap([Census.Measure].init) + measured.counts.flatMap([Census.Measure].init)
                + measured.hops.flatMap([Census.Measure].init)
            let timed = sweep.measures.filter { !based($0.repository, $0.head) }
            try Census.Query.Measuring(numbers + measured.measures, based: true, run: sweep.run, at: sweep.at).run(connection)
            try Census.Query.Measuring(timed, based: false, run: sweep.run, at: sweep.at).run(connection)
            guard !moved.isEmpty else { return sweep }
            return sweep.filtered { repository, head in
                !(based(repository, head) && moved.contains(repository.underlying.lowercased()))
            }
        }
    }
#endif
