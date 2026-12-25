#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Measure {
        @Table("timedMeasures")
        @Mapped(Census.Measure.self)
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            @Convert(Census.Repository.ID.lowercased) public let repository: String
            public let head: String
            @Convert(Census.Stored.kind) public let platform: String
            public let suite: String
            public let metric: String
            @Convert(Census.Stored.counted) public let value: Int
            @Convert(Census.Stored.load) public let load: String?
            @Convert(Census.Stored.cardinalIfAny) public let before: Int?
            @Convert(Census.Stored.factor) public let factor: Int?
            @Convert(Census.Stored.factor) public let reached: Int?
            public let run: String
            public let at: Time.Instant
        }
    }

    extension SQL.Where where From == Census.Measure.Record {
        public func of(_ repository: Census.Repository.ID, metric: Census.Measure.Metric) -> Self {
            self.where { $0.repository.eq(repository.underlying.lowercased()) && $0.metric.eq(metric.rawValue) }
        }

        public func of(_ repositories: [String], platform: String, metrics: [String]) -> Self {
            self.where { $0.repository.in(repositories) && $0.platform.eq(platform) && $0.metric.in(metrics) }
        }

        public func at(_ heads: [String]) -> Self {
            self.where { $0.head.in(heads) }
        }

        public func outside(_ heads: [String]) -> Self {
            self.where { !$0.head.in(heads) }
        }

        public func current() -> Self {
            self.where { !Census.Placement.Record.all.based($0.repository, at: $0.head).exists() }
        }

        public func loaded() -> Self {
            self.where { $0.load.isNot(nil) }
        }

        public func reached(under load: Census.Measure.Load) -> some SQL::SQL.Statement<(String, String, Int?)> {
            self.where { $0.load.eq(String?.some(load.rawValue)) }.select { ($0.suite, $0.metric, $0.reached) }
        }

        public func gaps(of repository: Census.Repository.ID?, hiding hidden: [String]) -> Self {
            let judged = Census.Measure.Metric.judged.map(\.rawValue)
            let noise = Int(clamping: Census.Measure.Factor.noise.thousandths)
            return self.where { $0.metric.in(judged) && $0.load.isNot(nil) }
                .where { $0.factor.gt(Int?.some(noise)) && !$0.repository.in(hidden) }
                .where { row in
                    if let repository { row.repository.eq(repository.underlying.lowercased()) }
                }
        }

        public func outside(run: String) -> Self {
            self.where { $0.run.neq(run) }
        }

        public func later(than at: Time.Instant) -> Self {
            self.where { $0.at.gt(at) }
        }
    }

    extension Census.Measure.Record {
        public static func upsertion(_ rows: [Self]) -> SQL::SQL.Insert<Self, ()> {
            Self.insert(
                values: { rows },
                existing: { ($0.repository, $0.head, $0.platform, $0.metric, $0.suite) },
                doUpdate: { row, excluded in
                    row.value = excluded.value
                    row.load = excluded.load
                    row.before = excluded.before
                    row.factor = excluded.factor
                    row.reached = excluded.reached
                    row.run = excluded.run
                    row.at = excluded.at
                }
            )
        }

        public static func removal(of repository: String, at head: String) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.eq(repository) && $0.head.eq(head) }.delete()
        }
    }
#endif
