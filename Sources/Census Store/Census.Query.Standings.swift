#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_3
    public import SQL
    import Standard_Library_Extensions
    import Sweep
    public import Time

    extension Census.Query {
        public struct Standings: Sendable {
            public let at: Time.Instant

            public let controls: Census.Controls

            public init(at: Time.Instant, controls: Census.Controls = .made) {
                self.at = at
                self.controls = controls
            }
        }
    }

    extension Census.Query.Standings: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> [Census.Standing] {
            guard let latest = try Census.Run.Record.latest.fetch.one(connection).flatMap({ $0 }) else { return [] }
            let run = Census.Run.ID(latest)
            var unpackaged: Swift.Set<Swift.String> = []
            if let read = try Census.Query.Latest().run(connection) {
                unpackaged = Swift.Set(try Census.Revision.Record.unpackaged(in: read).fetch.all(connection, maximum: Census.Bound.fleet))
            }
            var packages: [Census.Standing.Package] = []
            for (repository, head, content, named, tested) in try Census.Revision.Record.all.sourced(in: run).fetch.all(connection, maximum: Census.Bound.fleet) {
                guard !unpackaged.contains(repository.lowercased()) else { continue }
                var source: Census.Source?
                if let content, !content.isEmpty {
                    source = .init(
                        content: content,
                        named: (named ?? "").split(separator: "\n").map(Swift.String.init),
                        tested: (tested ?? "").split(separator: "\n").map(Swift.String.init)
                    )
                }
                packages.append(.init(repository: .init(repository), head: Git.Object.ID(rawValue: head), source: source))
            }
            packages.sort { $0.repository.underlying < $1.repository.underlying }
            let newest = try Census.Measured.Record.newest.fetch.all(connection, maximum: Census.Bound.fleet).compactMap(Census.Measured.init)
            let settings = try Census.Standing.Setting.Record.fetch.all(connection, maximum: Census.Bound.fleet).compactMap(Census.Standing.Setting.init)
            let present = Census.Standing.Present(packages: packages, newest: newest, settings: settings)
            var keyed: [Census.Measured] = []
            try Swift.Set(present.keys.values).sorted().forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                keyed += try Census.Measured.Record.all.keyed(Swift.Array(chunk)).fetch.all(connection, maximum: Census.Bound.fleet).compactMap(Census.Measured.init)
            }
            var lint: [Census.Lint] = []
            try packages.compactMap { $0.head?.description }.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                lint += try Census.Lint.Record.of(heads: Swift.Array(chunk)).fetch.all(connection, maximum: Census.Bound.fleet).compactMap(Census.read)
            }
            var refused: [Census.Repository.ID: [Census.Readiness.Reason]] = [:]
            for finding in try Census.Query.Risen(in: packages.map(\.repository)).run(connection) {
                refused[finding.repository, default: []].append(.init(kind: .rule(finding.rule), state: .red, text: "red, \(finding.detail)"))
            }
            if let shown = try Census.Query.Shown(or: nil).run(connection) {
                let cycles =
                    try Census.Query.Derived(shown).run(connection)
                    ? try Census.Query.Stored(of: [.packageCycle], in: shown).run(connection)
                    : try Census.Query.Findings(of: [.packageCycle], in: shown).run(connection)
                for finding in cycles {
                    for member in finding.cycle {
                        refused[.init(member.underlying), default: []].append(.init(kind: .rule(finding.rule), state: .red, text: finding.detail))
                    }
                }
            }
            var zeroed: Swift.Set<Swift.String> = []
            try packages.map { $0.repository.underlying.lowercased() }.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                zeroed.formUnion(try Census.Lint.Record.zeroed(in: Swift.Array(chunk)).fetch.all(connection, maximum: Census.Bound.fleet))
            }
            var readied: [Census.Repository.ID: Time.Instant] = [:]
            for (repository, moment) in try Census.Standing.Record.readiness.fetch.all(connection, maximum: Census.Bound.fleet) {
                if let moment { readied[.init(repository)] = moment }
            }
            let forks = try Census.Check.Forks(judging: keyed.map(\.check), on: connection)
            var judged: [Census.Standing.Present.Gate: Census.Check] = [:]
            for row in keyed where row.state == .red {
                let gate = Census.Standing.Present.Gate(repository: .init(row.repository.underlying.lowercased()), kind: row.kind)
                if present.keys[gate] == row.measurement.key { judged[gate] = forks.judged(row.check) }
            }
            let standings = [Census.Standing](
                present,
                keyed: keyed,
                judged: judged,
                lint: lint,
                exceptions: try Census.Query.Exceptions().run(connection),
                refused: refused,
                zeroed: zeroed,
                readied: readied,
                at: at,
                controls: controls
            )
            try standings.map(Census.Standing.Record.init).forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                try Census.Standing.Record.upsertion(Swift.Array(chunk)).execute(connection)
            }
            return standings
        }
    }
#endif
