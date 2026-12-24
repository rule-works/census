#if SQL
    public import Census
    import Optic
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Check {
        @Table("checks")
        @Mapped(Census.Check.self)
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            @Convert(Census.Repository.ID.lowercased) public let repository: String
            public let head: String
            public let kind: String
            public let state: String
            public let since: Time.Instant
            public let detail: String
            @Convert(Census.Stored.cardinalIfAny) public let tests: Int?
            @Convert(Census.Stored.cardinalIfAny) public let passed: Int?
            public let untested: String?
            public let run: String
            public let at: Time.Instant
        }
    }

    extension Census.Check.Record {
        public static func latest(_ asked: Census.Pages.Checks.Input) -> SQL::SQL.SelectOf<Self> {
            let parts = #matching(asked, Census.Check.Record.self, \.repository, \.kind, \.state, then: \.state)
            let newest = parts.first.newest(per: { ($0.repository, $0.kind) }, by: { ($0.at, $0.head) })
            return newest + parts.then
        }
    }

    extension Census.Check.Record {
        public static func upsertion(_ rows: [Self]) -> SQL::SQL.Insert<Self, ()> {
            let verdicts = Census.Check.State.allCases.filter(\.isVerdict).map(\.description)
            return Self.insert(
                values: { rows },
                existing: { ($0.repository, $0.head, $0.kind) },
                where: { _ in return [] },
                doUpdate: { row, excluded in
                    row.since = SQL::SQL.Case<Bool, Time.Instant>()
                        .when(Self.columns.state.eq(excluded.state), then: Self.columns.since)
                        .else(excluded.at)
                    row.state = excluded.state
                    row.detail = excluded.detail
                    row.tests = excluded.tests
                    row.passed = excluded.passed
                    row.untested = excluded.untested
                    row.run = excluded.run
                    row.at = excluded.at
                },
                where: { row, excluded in
                    (excluded.state.in(verdicts) && (!row.state.in(verdicts) || row.at.lte(excluded.at)))
                        || (!row.state.in(verdicts) && row.at.lte(excluded.at))
                }
            )
        }
    }

    extension Census.Check.Record {
        public static func latest(of repository: String, kind: Census.Check.Kind) -> some SQL::SQL.Statement<Time.Instant?> {
            Self.where { $0.repository.eq(repository) && $0.kind.eq(kind.rawValue) }.select { $0.at.max() }
        }

        public static func of(heads: [String]) -> SQL::SQL.Where<Self> {
            Self.where { $0.head.in(heads) }
        }

        public static func verdicts(of repositories: [String]) -> SQL.Expression<Self> {
            let verdicts = Census.Check.State.allCases.filter(\.isVerdict).map(\.description)
            let held = Self.where { $0.repository.in(repositories) && $0.state.in(verdicts) }
            return SQL.Expression(
                SQL::SQL.With {
                    held
                        .group { ($0.repository, $0.kind) }
                        .select { Census.Check.Latest.Columns(repository: $0.repository, kind: $0.kind, at: $0.at.max()) }
                } query: {
                    held.join(Census.Check.Latest.all) { row, latest in
                        row.repository.eq(latest.repository) && row.kind.eq(latest.kind) && latest.at.is(row.at)
                    }
                    .select { row, _ in row }
                }
            )
        }
    }
#endif

#if SQL
    extension Census.Check.Record {
        public static func later(than at: Time.Instant, kind: Census.Check.Kind, in repositories: [String]) -> some SQL::SQL.Statement<String> {
            Self.where { $0.repository.in(repositories) && $0.kind.eq(kind.rawValue) && $0.at.gt(at) }
                .group { $0.repository }
                .select { $0.repository }
        }
    }
#endif

#if SQL
    extension Census.Check.Record {
        public static func elsewhere(of repositories: [String], than heads: [String]) -> some SQL::SQL.Statement<String> {
            Self.where { $0.repository.in(repositories) && !$0.head.in(heads) }.group { $0.repository }.select { $0.repository }
        }
    }
#endif

#if SQL
    extension Census.Check.Record {
        public static func removal(before horizon: Time.Instant) -> SQL::SQL.DeleteOf<Self> {
            let verdicts = Census.Check.State.allCases.filter(\.isVerdict).map(\.description)
            return Self.where { check in
                let judged: some SQL::SQL.Query.Expression<Bool> = Self.all.as(Census.Check.Later.self)
                    .where { $0.repository.eq(check.repository) && $0.kind.eq(check.kind) && $0.state.in(verdicts) && $0.at.gt(check.at) }
                    .exists()
                return check.at.lt(horizon) && judged
            }
            .delete()
        }
    }
#endif
