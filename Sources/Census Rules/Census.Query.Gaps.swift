#if Rules
    public import Cardinal
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Tagged

    extension Census.Query {
        public struct Gaps: Sendable {
            public let repository: Census.Repository.ID?
            public let hidden: [Swift.String]
            public let limit: Cardinal

            public init(of repository: Census.Repository.ID?, hiding hidden: [Swift.String], limit: Cardinal) {
                self.repository = repository
                self.hidden = hidden
                self.limit = limit
            }
        }
    }

    extension Census.Query.Gaps: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Gaps {
            let slower = Census.Measure.Record.all.gaps(of: repository, hiding: hidden)
            let total = try slower.fetch.count(connection)
            guard total > 0 else { return .init(gaps: []) }
            let forks = try slower.group { $0.repository }.select { $0.repository }.fetch.all(connection, maximum: Census.Bound.fleet)
            var beneath: [Swift.String: [Census.Gap.Beneath]] = [:]
            if let run = try Census.Query.Shown(or: nil).run(connection) {
                beneath = Self.beneath(Swift.Set(forks), in: try Census.Query.Taken(of: run).run(connection).out)
            }
            let worst = try Census.Measure.Ranked.worst(slower, of: Swift.Int(clamping: limit)).fetch.all(connection, maximum: Census.Bound.fleet)
            let gaps = worst.compactMap(Census.read).compactMap { Census.Gap($0, beneath: beneath[$0.repository.underlying] ?? []) }
            return .init(ranking: gaps, of: total, limit: limit)
        }
    }

    extension Census.Query.Gaps {
        static func beneath(
            _ forks: Swift.Set<Swift.String>,
            in out: [Swift.String: Swift.Set<Swift.String>]
        ) -> [Swift.String: [Census.Gap.Beneath]] {
            var users: [Swift.String: Swift.Int] = [:]
            var taken: [Swift.String: Swift.Set<Swift.String>] = [:]
            for (source, targets) in out {
                let fork = source.lowercased()
                if forks.contains(fork) { taken[fork, default: []].formUnion(targets) }
                for target in targets { users[target, default: 0] += 1 }
            }
            return taken.mapValues { targets in
                targets.map { Census.Gap.Beneath(repository: .init($0), users: Cardinal(UInt(users[$0] ?? 0))) }
                    .sorted { ($1.users, $0.repository.underlying) < ($0.users, $1.repository.underlying) }
            }
        }
    }
#endif
