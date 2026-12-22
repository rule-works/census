#if SQL
    import Cardinal
    public import Census
    import Git
    public import SQL
    import SQL_Macros
    import Tagged

    extension Census.Comparison.Row {
        @Selection
        public struct Record: Equatable, Sendable {
            public let metric: String
            public let platform: String
            public let suite: String
            public let before: Int?
            public let after: Int?
            public let head: String?
        }
    }

    extension Census.Comparison.Row {
        public init?(_ record: Record) {
            guard let metric = Census.Measure.Metric(rawValue: record.metric) else { return nil }
            func cardinal(_ value: Int?) -> Cardinal? { value.flatMap { UInt(exactly: $0) }.map(Cardinal.init) }
            self.init(
                metric: metric,
                platform: Census.Check.Kind(rawValue: record.platform),
                suite: record.suite,
                before: cardinal(record.before),
                after: cardinal(record.after),
                head: record.head.flatMap(Git.Object.ID.init(rawValue:))
            )
        }
    }

    extension Census.Comparison.Row.Record {
        typealias Side = Census.Comparison.Side

        public static func of(
            _ repository: String,
            formerly names: [String],
            baseline: String,
            revisions: (before: Int?, after: Int?)
        ) -> SQL.Expression<Self> {
            let before = revisions.before ?? 0
            let after = revisions.after ?? 0
            let tools = Census.Lint.Record.where { $0.repository.eq(repository) }
                .group { ($0.repository, $0.tool) }
                .select { Census.Lint.Latest.Columns(repository: $0.repository, tool: $0.tool, at: $0.at.max()) }
            let sides = Side.measured(of: [repository] + names, at: baseline)
                .union(.all, Side.timed(of: repository, outside: baseline))
                .union(.all, Side.linted(of: repository))
                .union(.all, Side.allocated(of: repository))
                .union(.all, Side.switching(of: repository))
                .union(.all, Side.spawning(of: repository))
                .union(.all, Side.files(of: before, based: true))
                .union(.all, Side.files(of: after, based: false))
                .union(.all, Side.targets(of: before, based: true))
                .union(.all, Side.targets(of: after, based: false))
                .union(.all, Side.types(of: before, based: true))
                .union(.all, Side.types(of: after, based: false))
                .union(.all, Side.dependencies(of: before, based: true))
                .union(.all, Side.dependencies(of: after, based: false))
            return SQL.Expression(
                SQL::SQL.With {
                    tools
                    sides
                } query: {
                    Side
                        .group { ($0.metric, $0.platform, $0.suite) }
                        .order { ($0.metric, $0.platform, $0.suite) }
                        .select { s in
                            Columns(
                                metric: s.metric,
                                platform: s.platform,
                                suite: s.suite,
                                before: s.value.max(filter: s.based),
                                after: s.value.max(filter: !s.based),
                                head: s.head.max(filter: !s.based)
                            )
                        }
                }
            )
        }
    }
#endif
