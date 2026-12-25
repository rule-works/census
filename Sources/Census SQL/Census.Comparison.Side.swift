#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Comparison {
        @Table("comparisonSides")
        public struct Side: SQL::SQL.Table, Equatable, Sendable {
            public let based: Bool
            public let platform: String
            public let suite: String
            public let metric: String
            public let value: Int
            public let head: String
            public let load: String?
            public let factor: Int?
            public let reached: Int?
        }
    }

    extension Census.Comparison.Side {
        static func measured(of names: [String], at baseline: String) -> some SQL::SQL.Query.Partial<Self> {
            Census.Measure.Record
                .where { $0.repository.in(names) && $0.head.eq(baseline) }
                .select { m in
                    Columns(based: true, platform: m.platform, suite: m.suite, metric: m.metric, value: m.value, head: m.head, load: m.load, factor: m.factor, reached: m.reached)
                }
        }

        static func timed(of repository: String, outside baselines: [String]) -> some SQL::SQL.Query.Partial<Self> {
            Census.Measure.Record
                .where { $0.repository.eq(repository) && !$0.head.in(baselines) }
                .select { m in
                    Columns(based: false, platform: m.platform, suite: m.suite, metric: m.metric, value: m.value, head: m.head, load: m.load, factor: m.factor, reached: m.reached)
                }
        }

        static func linted(of repository: String, outside baselines: [String]) -> some SQL::SQL.Query.Partial<Self> {
            let metric = Census.Measure.Metric.findings.rawValue
            return Census.Lint.Record.latest(in: [repository])
                .where { $0.measured && !$0.head.in(baselines) }
                .select { row in
                    Columns(based: false, platform: "", suite: row.tool, metric: metric, value: row.findings, head: row.head)
                }
        }

        static func allocated(of repository: String, outside baselines: [String]) -> some SQL::SQL.Query.Partial<Self> {
            let metric = Census.Measure.Metric.allocations.rawValue
            return Census.Allocation.Count.Record
                .where { $0.repository.eq(repository) && !$0.head.in(baselines) }
                .select { c in
                    let suite: some SQL::SQL.Query.Expression<String> = c.target + Census.Measure.separator + c.call
                    return Columns(based: false, platform: "", suite: suite, metric: metric, value: c.count, head: c.head, load: String?.none, factor: Int?.none, reached: Int?.none)
                }
        }

        static func switching(of repository: String, outside baselines: [String]) -> some SQL::SQL.Query.Partial<Self> {
            let metric = Census.Measure.Metric.switches.rawValue
            return Census.Hop.Count.Record
                .where { $0.repository.eq(repository) && !$0.head.in(baselines) }
                .select { h in Columns(based: false, platform: "", suite: "", metric: metric, value: h.switches, head: h.head, load: String?.none, factor: Int?.none, reached: Int?.none) }
        }

        static func spawning(of repository: String, outside baselines: [String]) -> some SQL::SQL.Query.Partial<Self> {
            let metric = Census.Measure.Metric.spawns.rawValue
            return Census.Hop.Count.Record
                .where { $0.repository.eq(repository) && !$0.head.in(baselines) }
                .select { h in Columns(based: false, platform: "", suite: "", metric: metric, value: h.spawns, head: h.head, load: String?.none, factor: Int?.none, reached: Int?.none) }
        }
    }

    extension Census.Comparison.Side {
        static func files(of revision: Int, based: Bool) -> some SQL::SQL.Query.Partial<Self> {
            let metric = Census.Measure.Metric.files.rawValue
            return Census.Revision.Record.where { $0.id.eq(revision) }
                .select { r in
                    let files: some SQL::SQL.Query.Expression<Int> = Census.Target.Record.all.built(in: revision).select { $0.files.sum() ?? 0 }
                    return Columns(based: based, platform: "", suite: "", metric: metric, value: files, head: r.head, load: String?.none, factor: Int?.none, reached: Int?.none)
                }
        }

        static func targets(of revision: Int, based: Bool) -> some SQL::SQL.Query.Partial<Self> {
            let metric = Census.Measure.Metric.targets.rawValue
            return Census.Revision.Record.where { $0.id.eq(revision) }
                .select { r in
                    let targets: some SQL::SQL.Query.Expression<Int> = Census.Target.Record.all.built(in: revision).select { $0.name.count() }
                    return Columns(based: based, platform: "", suite: "", metric: metric, value: targets, head: r.head, load: String?.none, factor: Int?.none, reached: Int?.none)
                }
        }

        static func types(of revision: Int, based: Bool) -> some SQL::SQL.Query.Partial<Self> {
            let metric = Census.Measure.Metric.types.rawValue
            return Census.Revision.Record.where { $0.id.eq(revision) }
                .select { r in
                    let types: some SQL::SQL.Query.Expression<Int> = Census.Declaration.Record.all.types(in: revision).select { $0.path.count() }
                    return Columns(based: based, platform: "", suite: "", metric: metric, value: types, head: r.head, load: String?.none, factor: Int?.none, reached: Int?.none)
                }
        }

        static func dependencies(of revision: Int, based: Bool) -> some SQL::SQL.Query.Partial<Self> {
            let metric = Census.Measure.Metric.dependencies.rawValue
            return Census.Revision.Record.where { $0.id.eq(revision) }
                .select { r in
                    let outside: some SQL::SQL.Query.Expression<Int> = Census.Dependency.Record.all.outside(in: revision)
                        .select { $0.identity.count(quantifier: .distinct) }
                    return Columns(based: based, platform: "", suite: "", metric: metric, value: outside, head: r.head, load: String?.none, factor: Int?.none, reached: Int?.none)
                }
        }
    }

    extension SQL.Where where From == Census.Target.Record {
        func built(in revision: Int) -> Self {
            self.where { $0.revision.eq(revision) && $0.kind.neq("test") }
        }
    }

    extension SQL.Where where From == Census.Declaration.Record {
        func types(in revision: Int) -> Self {
            let kinds = [Census.Declaration.Kind.struct, .enum, .class, .actor, .protocol].map(\.rawValue)
            return self.where { $0.revision.eq(revision) && $0.kind.in(kinds) }
        }
    }

    extension SQL.Where where From == Census.Dependency.Record {
        func outside(in revision: Int) -> Self {
            let kinds = [Census.Dependency.Kind.url, .registry].map(\.rawValue)
            return self.where { $0.revision.eq(revision) && $0.kind.in(kinds) }
                .where { dependency in
                    !Census.Placement.Record.where { placement in
                        let slug: some SQL::SQL.Query.Expression<String> = placement.owner + "/" + placement.name.lower()
                        return dependency.repository.is(slug)
                    }
                    .exists()
                }
        }
    }
#endif
