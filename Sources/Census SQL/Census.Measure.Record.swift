#if SQL
    import Cardinal
    public import Census
    import Git
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Measure {
        @Table("timedMeasures")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let head: String
            public let platform: String
            public let suite: String
            public let metric: String
            public let value: Int
            public let run: String
            public let at: Time.Instant

            public init(_ measure: Census.Measure) {
                repository = measure.repository.underlying.lowercased()
                head = measure.head.rawValue
                platform = measure.platform?.rawValue ?? ""
                suite = measure.suite
                metric = measure.metric.rawValue
                value = Int(clamping: measure.value)
                run = measure.run
                at = measure.at
            }
        }
    }

    extension Census.Measure {
        public init?(_ record: Record) {
            guard let head = Git.Object.ID(rawValue: record.head), let metric = Metric(rawValue: record.metric) else { return nil }
            self.init(
                repository: Census.Repository.ID(record.repository),
                head: head,
                platform: Census.Check.Kind(rawValue: record.platform),
                suite: record.suite,
                metric: metric,
                value: Cardinal(UInt(Swift.max(0, record.value))),
                run: record.run,
                at: record.at
            )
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

        public func current() -> Self {
            self.where { !Census.Placement.Record.all.based($0.repository, at: $0.head).exists() }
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
