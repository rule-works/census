#if Store
    import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Standard_Library_Extensions
    public import Time

    extension Census.Query {
        public struct Measuring: Sendable {
            public let measures: [Census.Measure]
            public let based: Swift.Bool
            public let run: Swift.String
            public let at: Time.Instant

            public init(_ measures: [Census.Measure], based: Swift.Bool, run: Swift.String, at: Time.Instant) {
                self.measures = measures
                self.based = based
                self.run = run
                self.at = at
            }
        }
    }

    extension Census.Query.Measuring: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) {
            for (platform, rows) in Swift.Dictionary(grouping: measures.map(Census.Measure.Record.init), by: \.platform).sorted(by: { $0.key < $1.key }) {
                let repositories = Swift.Set(rows.map(\.repository)).sorted()
                try repositories.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.Error) in
                    let named = Swift.Set(chunk)
                    let own = rows.filter { named.contains($0.repository) }
                    let metrics = Swift.Set(own.map(\.metric)).sorted()
                    let asked = Census.Measure.Record.all.of(Swift.Array(chunk), platform: platform, metrics: metrics)
                    let held = based ? asked.at(Swift.Set(own.map(\.head)).sorted()) : asked.current()
                    try Census.Query.Proceeding().run(connection)
                    let later = Swift.Set(try held.later(than: at).group { $0.repository }.select { $0.repository }.fetch.all(connection, maximum: Census.Bound.fleet))
                    var fresh: [Swift.String: Census.Measure.Record] = [:]
                    for row in own where !later.contains(row.repository) {
                        fresh["\(row.repository)\u{0}\(row.metric)\u{0}\(row.suite)"] = row
                    }
                    guard !fresh.isEmpty else { return }
                    let left = Swift.Array(later)
                    try held.outside(run: run).where { !$0.repository.in(left) }.delete().execute(connection)
                    try fresh.keys.sorted().compactMap { fresh[$0] }.forEach(maximum: SQL::SQL.Batch.maximum) { stored throws(ISO.`9075`.Error) in
                        try Census.Measure.Record.upsertion(Swift.Array(stored)).execute(connection)
                    }
                }
            }
        }
    }
#endif
