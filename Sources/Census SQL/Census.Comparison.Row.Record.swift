#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged

    extension Census.Comparison.Row {
        @Selection
        @Mapped(Census.Comparison.Row.self)
        public struct Record: Equatable, Sendable {
            public let metric: String
            @Convert(Census.Stored.kind) public let platform: String
            public let suite: String
            @Convert(Census.Stored.cardinalIfAny) public let before: Int?
            @Convert(Census.Stored.cardinalIfAny) public let after: Int?
            @Convert(Census.Stored.commitIfAny) public let head: String?
            @Convert(Census.Stored.load) public let load: String?
            @Convert(Census.Stored.factor) public let factor: Int?
            @Convert(Census.Stored.factor) public let reached: Int?
        }
    }

    extension Census.Comparison.Row.Record {
        typealias Side = Census.Comparison.Side

        public static func of(
            _ repository: String,
            formerly names: [String],
            baseline: String,
            outside baselines: [String],
            revisions: (before: Int?, after: Int?)
        ) -> SQL.Expression<Self> {
            let before = revisions.before ?? 0
            let after = revisions.after ?? 0
            let sides = Side.measured(of: [repository] + names, at: baseline)
                .union(.all, Side.timed(of: repository, outside: baselines))
                .union(.all, Side.linted(of: repository, outside: baselines))
                .union(.all, Side.allocated(of: repository, outside: baselines))
                .union(.all, Side.switching(of: repository, outside: baselines))
                .union(.all, Side.spawning(of: repository, outside: baselines))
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
                                head: s.head.max(filter: !s.based),
                                load: s.load.max(filter: !s.based),
                                factor: s.factor.max(filter: !s.based),
                                reached: s.reached.max(filter: !s.based)
                            )
                        }
                }
            )
        }
    }
#endif
