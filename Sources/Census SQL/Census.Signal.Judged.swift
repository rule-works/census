#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Time

    extension Census.Signal {
        @Table("judgedResults")
        public struct Judged: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let head: String
            public let state: String
            public let reason: String
            public let detail: String
            public let testSeconds: Int?
            public let at: Time.Instant
            public let rank: Int
        }
    }

    extension Census.Signal.Judged {
        public static func statement(kind: String) -> some SQL::SQL.Query.Partial<Self> {
            let states = Census.Check.State.allCases.filter { $0 != .notrun }.map(\.rawValue)
            return Census.Result.Record
                .join(Census.Sweep.Record.all) { r, s in r.sweep.eq(s.id) && s.kind.eq(kind) }
                .where { r, _ in r.state.in(states) }
                .select { r, s in
                    Columns(
                        repository: r.repository,
                        head: r.head,
                        state: r.state,
                        reason: r.reason,
                        detail: r.detail,
                        testSeconds: r.testSeconds,
                        at: s.at,
                        rank: SQL::SQL.Window.rowNumber().over {
                            $0.partition(by: r.repository).order(by: s.at.desc()).order(by: s.id.desc())
                        }
                    )
                }
        }
    }

    extension Census.Signal.Judged {
        public static var latest: SQL::SQL.Where<Self> { Self.where { $0.rank.eq(1) } }

        public static func latest(_ state: Census.Check.State) -> SQL::SQL.Where<Self> {
            latest.where { $0.state.eq(state.rawValue) }
        }
    }
#endif
