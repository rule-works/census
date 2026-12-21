#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Signal {
        @Table("unsteadyHeads")
        public struct Unsteady: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let head: String
        }
    }

    extension Census.Signal.Unsteady {
        public static var statement: some SQL::SQL.Query.Partial<Self> {
            let failing = [Census.Result.Reason.test, .timeout].map(\.rawValue)
            return Census.Signal.Judged
                .group { ($0.repository, $0.head) }
                .having { j in
                    let green: some SQL::SQL.Query.Expression<Bool> = j.state.eq(Census.Check.State.green.rawValue)
                    let failed: some SQL::SQL.Query.Expression<Bool> = j.state.eq(Census.Check.State.red.rawValue) && j.reason.in(failing)
                    return j.head.count(filter: green).gt(0) && j.head.count(filter: failed).gt(0)
                }
                .select { Columns(repository: $0.repository, head: $0.head) }
        }
    }
#endif
