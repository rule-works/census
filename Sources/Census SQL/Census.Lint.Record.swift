#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Lint {
        @Table("lint")
        @Mapped(Census.Lint.self)
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            @Convert(Census.Repository.ID.lowercased) public let repository: String
            public let head: String
            public let tool: String
            public let measured: Bool
            @Convert(Census.Stored.cardinal) public let findings: Int
            @Convert(Census.Stored.cardinal) public let notes: Int
            public let run: String
            public let at: Time.Instant
        }
    }

    extension SQL.Where where From == Census.Lint.Record {
        func of(_ repository: Census.Repository.ID?) -> Self {
            self.where { if let repository { $0.repository.eq(repository.underlying.lowercased()) } }
        }

        func newest() -> SQL::SQL.SelectOf<Census.Lint.Record> {
            newest(per: { ($0.repository, $0.tool) }, by: { ($0.at, $0.head) })
        }
    }

    extension Census.Lint.Record {
        public static func latest(repository: Census.Repository.ID?, tool: Census.Lint.Tool?) -> SQL::SQL.SelectOf<Self> {
            Self.all.of(repository).where { if let tool { $0.tool.eq(tool.rawValue) } }.newest()
                .order { $0.repository }
                .order {
                    SQL::SQL.Case<Bool, Int>()
                        .when($0.tool.eq(Census.Lint.Tool.swiftLinter.rawValue), then: 0)
                        .when($0.tool.eq(Census.Lint.Tool.swiftFormat.rawValue), then: 1)
                        .else(2)
                }
        }
    }

    extension Census.Lint.Record {
        public static func upsertion(_ rows: [Self]) -> SQL::SQL.Insert<Self, ()> {
            Self.insert(
                values: { rows },
                existing: { ($0.repository, $0.head, $0.tool) },
                where: { _ in return [] },
                doUpdate: { row, excluded in
                    row.measured = excluded.measured
                    row.findings = excluded.findings
                    row.notes = excluded.notes
                    row.run = excluded.run
                    row.at = excluded.at
                },
                where: { row, excluded in row.at.lte(excluded.at) }
            )
        }
    }

    extension Census.Lint.Record {
        public static func removal(of repositories: [String]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.in(repositories) }.delete()
        }

        public static func of(heads: [String]) -> SQL::SQL.Where<Self> {
            Self.where { $0.head.in(heads) }
        }
    }
#endif

#if SQL
    extension Census.Lint.Record {
        public static func latest(in repositories: [String]) -> SQL::SQL.SelectOf<Self> {
            Self.where { $0.repository.in(repositories) }.newest()
        }

        public static func replaced(in repositories: [String], run: String, at: Time.Instant) -> some SQL::SQL.Statement<(String, String)> {
            latest(in: repositories).where { $0.run.eq(run) && $0.at.eq(at) }.select { ($0.repository, $0.tool) }
        }
    }
#endif

#if SQL
    extension Census.Lint.Record {
        public static func zeroed(in repositories: [String]?) -> some SQL::SQL.Statement<String> {
            var clean = Self.where { $0.measured && $0.findings.eq(0) }
            if let repositories { clean = clean.where { $0.repository.in(repositories) } }
            return
                clean
                .group { ($0.repository, $0.head) }
                .having { $0.tool.count().eq(Census.Lint.Tool.allCases.count) }
                .select { $0.repository }
        }

        public static func standing(repository: Census.Repository.ID?) -> SQL::SQL.SelectOf<Self> {
            let zeroed = Self.zeroed(in: repository.map { [$0.underlying.lowercased()] })
            return Self.where { $0.repository.in(zeroed) }.of(repository).newest()
        }
    }
#endif

#if SQL
    extension Census.Lint.Record {
        public static func removal(before horizon: Time.Instant) -> SQL::SQL.DeleteOf<Self> {
            Self.where { count in
                let later: some SQL::SQL.Query.Expression<Bool> = Self.all.as(Census.Lint.Later.self)
                    .where { $0.repository.eq(count.repository) && $0.tool.eq(count.tool) && $0.at.gt(count.at) }
                    .exists()
                let clean = Self.all.as(Census.Lint.Later.self)
                    .where { $0.repository.eq(count.repository) && $0.measured && $0.findings.eq(0) }
                    .group { $0.head }
                    .having { $0.tool.count().eq(Census.Lint.Tool.allCases.count) }
                    .order { ($0.at.max().desc(), $0.head) }
                    .limit(1)
                    .select { $0.head }
                return count.at.lt(horizon) && later && !count.head.in(clean)
            }
            .delete()
        }
    }
#endif
