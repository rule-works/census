#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Signal {
        @Table("usualTestTimes")
        public struct Usual: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let testSeconds: Int
            public let rank: Int
            public let timed: Int
        }
    }

    extension Census.Signal.Usual {
        public static var statement: some SQL::SQL.Query.Partial<Self> {
            let green = Census.Check.State.green.rawValue
            return Census.Signal.Judged.latest(.green)
                .join(Census.Signal.Judged.all.as(Census.Signal.Earlier.self)) { l, e in
                    let earlier: some SQL::SQL.Query.Expression<Bool> = e.repository.eq(l.repository) && e.rank.gt(1)
                    return earlier && e.at.gte(l.at.subtracting(days: Census.Signal.days))
                }
                .where { _, e in e.state.eq(green) && e.testSeconds.isNot(nil) }
                .select { _, e in
                    Columns(
                        repository: e.repository,
                        testSeconds: e.testSeconds ?? 0,
                        rank: SQL::SQL.Window.rowNumber().over { $0.partition(by: e.repository).order(by: e.testSeconds) },
                        timed: SQL::SQL.Window.Function(aggregate: e.testSeconds.count()).over { $0.partition(by: e.repository) }
                    )
                }
        }

        public static var median: SQL::SQL.Where<Self> { Self.where { $0.rank.eq($0.timed / 2 + 1) } }
    }
#endif
