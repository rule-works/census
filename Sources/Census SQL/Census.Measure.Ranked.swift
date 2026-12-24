#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Measure {
        @Table("rankedMeasures")
        public struct Ranked: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let head: String
            public let platform: String
            public let metric: String
            public let suite: String
            public let rank: Int
        }
    }

    extension Census.Measure.Ranked {
        static func statement(_ measures: SQL::SQL.Where<Census.Measure.Record>) -> some SQL::SQL.Query.Partial<Self> {
            measures.select { m in
                Columns(
                    repository: m.repository,
                    head: m.head,
                    platform: m.platform,
                    metric: m.metric,
                    suite: m.suite,
                    rank: SQL::SQL.Window.rowNumber().over {
                        $0.partition(by: m.repository).order(by: m.factor.desc()).order(by: m.platform).order(by: m.metric).order(by: m.suite)
                    }
                )
            }
        }

        public static func worst(_ measures: SQL::SQL.Where<Census.Measure.Record>, of limit: Int) -> SQL.Expression<Census.Measure.Record> {
            SQL.Expression(
                SQL::SQL.With {
                    Self.statement(measures)
                } query: {
                    measures.where { m in
                        Self.where { r in
                            let place: some SQL::SQL.Query.Expression<Bool> = r.repository.eq(m.repository) && r.head.eq(m.head) && r.platform.eq(m.platform)
                            return place && r.metric.eq(m.metric) && r.suite.eq(m.suite) && r.rank.lte(limit)
                        }
                        .exists()
                    }
                }
            )
        }
    }
#endif
