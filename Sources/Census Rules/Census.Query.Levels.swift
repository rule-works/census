#if Rules
    public import Cardinal
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Levels: Sendable {
            public let repository: Census.Repository.ID
            public let limit: Cardinal

            public init(of repository: Census.Repository.ID, limit: Cardinal = 20) {
                self.repository = repository
                self.limit = limit
            }
        }
    }

    extension Census.Query.Levels: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Finding.Level] {
            let runs = try Census.Finding.Level.Record.counted(of: repository, limit: limit).fetch.all(connection, maximum: Census.Bound.fleet)
            var held: [Swift.Int: [Swift.String: Census.Finding.Level.Record]] = [:]
            for row in try Census.Finding.Level.Record.of(repository, in: runs.map(\.0)).fetch.all(connection, maximum: Census.Bound.fleet) {
                held[row.run, default: [:]][row.rule] = row
            }
            return runs.flatMap { run, at in
                Census.Rule.measures.map { rule in
                    let row = held[run]?[rule.rawValue]
                    return Census.Finding.Level(
                        run: Census.Run.ID(run),
                        at: at,
                        rule: rule,
                        findings: Cardinal(Swift.UInt(Swift.max(0, row?.findings ?? 0))),
                        exceptions: Cardinal(Swift.UInt(Swift.max(0, row?.exceptions ?? 0)))
                    )
                }
            }
        }
    }
#endif
