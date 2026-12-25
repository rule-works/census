#if Store
    public import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Standard_Library_Extensions

    extension Census.Query {
        public struct Speeding: Sendable {
            public let speed: Census.Speed

            public init(_ speed: Census.Speed) {
                self.speed = speed
            }
        }
    }

    extension Census.Query.Speeding: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Cardinal {
            let repository = speed.repository.underlying.lowercased()
            let baseline = speed.baseline.description
            let placement = try Census.Placement.Record.all.compared(repository, at: baseline).fetch.one(connection).flatMap(Census.Placement.init)
            guard let placement, !placement.statement.baselines.contains(where: { $0.commit == speed.head }) else { return 0 }
            let baselines = placement.statement.baselines.map(\.commit.description)
            let metrics = Census.Measure.Metric.allCases.map(\.rawValue)
            let own = Census.Measure.Record.all.of([repository], platform: speed.platform.rawValue, metrics: metrics).loaded()
            guard try !own.outside(baselines).later(than: speed.at).fetch.exists(connection) else { return 0 }
            var reached: [Census.Speed.Amount.Key: Census.Measure.Factor] = [:]
            for (suite, metric, lowest) in try own.outside(baselines).reached(under: speed.load).fetch.all(connection, maximum: Census.Bound.fleet) {
                guard let metric = Census.Measure.Metric(rawValue: metric), let lowest, let factor = Swift.UInt(exactly: lowest) else { continue }
                reached[.init(suite: suite, metric: metric)] = .init(thousandths: Cardinal(factor))
            }
            try own.outside(baselines.filter { $0 != baseline }).delete().execute(connection)
            let rows = (speed.original + speed.measures(reached: reached)).map(Census.Measure.Record.init)
            try rows.forEach(maximum: SQL::SQL.Batch.maximum) { stored throws(ISO.`9075`.Error) in
                try Census.Measure.Record.upsertion(Swift.Array(stored)).execute(connection)
            }
            return Cardinal(UInt(speed.amounts.count))
        }
    }
#endif
