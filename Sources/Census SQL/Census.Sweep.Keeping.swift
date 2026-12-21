#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Sweep {
        public struct Keeping: Sendable {
            public let kinds: [String]
            public let newest: Int

            public init(kinds: [String], newest: Int) {
                self.kinds = kinds
                self.newest = newest
            }
        }
    }

    extension Census.Sweep.Keeping {
        public func keeps(_ sweep: some SQL::SQL.Query.Expression<Int>) -> some SQL::SQL.Query.Expression<Bool> {
            Census.Sweep.Record
                .where { s in s.id.eq(sweep) && s.kind.in(kinds) }
                .where { s in
                    let newer = Census.Sweep.Record.all.as(Census.Sweep.Other.self)
                        .where { $0.kind.eq(s.kind) }
                        .order { ($0.at.desc(), $0.id.desc()) }
                        .limit(newest)
                        .select { $0.id }
                    let latest = Census.Sweep.Record.all.as(Census.Sweep.Other.self)
                        .where { $0.kind.eq(s.kind) }
                        .order { $0.at.desc() }
                        .limit(1)
                        .select { $0.at.day() }
                    let day: some SQL::SQL.Query.Expression<Bool> = s.at.gte(latest)
                    return s.id.in(newer) || day
                }
                .exists()
        }
    }
#endif
