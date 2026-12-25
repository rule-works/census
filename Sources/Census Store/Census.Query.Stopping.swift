#if Store
    public import Census
    public import Census_Rules
    public import Census_SQL
    public import ISO_9075_3
    public import SQL
    import Tagged
    import Time

    extension Census.Query {
        public struct Stopping: Sendable {
            public let rows: [Census.Check.Record]

            public init(_ rows: [Census.Check.Record]) {
                self.rows = rows
            }
        }
    }

    extension Census.Query.Stopping: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) {
            let kinds = Swift.Dictionary(grouping: rows, by: \.kind)
            for kind in kinds.keys.sorted() {
                let checks = kinds[kind] ?? []
                let verdicts = checks.filter { Census.Check.State(rawValue: $0.state)?.isVerdict == true }.map(\.repository)
                if !verdicts.isEmpty { try Census.Signal.Record.resumption(kind: kind, in: verdicts).execute(connection) }
                let unrun = checks.filter { $0.state == Census.Check.State.notrun.rawValue }
                guard !unrun.isEmpty, let measured = Census.Check.Kind(rawValue: kind) else { continue }
                var worked: [Swift.String: Swift.Int64] = [:]
                for (repository, at) in try Census.Check.Record.worked(kind: kind, in: unrun.map(\.repository)).fetch.all(connection, maximum: Census.Bound.fleet) {
                    worked[repository] = at?.seconds
                }
                let stopped = unrun.filter { check in worked[check.repository].map { $0 <= check.at.seconds } ?? false }
                guard !stopped.isEmpty else { continue }
                try Census.Signal.Record.resumption(kind: kind, in: stopped.map(\.repository)).execute(connection)
                let signals = stopped.map { check in
                    Census.Signal.Record(.init(signal: .stopped, repository: .init(check.repository), kind: measured, detail: check.detail))
                }
                try Census.Signal.Record.insertion(signals).execute(connection)
            }
        }
    }
#endif
