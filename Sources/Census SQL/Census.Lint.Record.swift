#if SQL
    public import Cardinal
    public import Census
    import Git
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Lint {
        @Table("lint")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let head: String
            public let tool: String
            public let measured: Bool
            public let findings: Int
            public let notes: Int
            public let run: String
            public let at: Time.Instant

            public init(_ lint: Census.Lint) {
                repository = lint.repository.underlying.lowercased()
                head = lint.head.rawValue
                tool = lint.tool.rawValue
                measured = lint.measured
                findings = Int(clamping: lint.findings)
                notes = Int(clamping: lint.notes)
                run = lint.run
                at = lint.at
            }
        }
    }

    extension Census.Lint {
        public init?(_ record: Record) {
            guard
                let head = Git.Object.ID(rawValue: record.head),
                let tool = Tool(rawValue: record.tool),
                let findings = UInt(exactly: record.findings),
                let notes = UInt(exactly: record.notes)
            else { return nil }
            self.init(
                repository: .init(record.repository),
                head: head,
                tool: tool,
                measured: record.measured,
                findings: Cardinal(findings),
                notes: Cardinal(notes),
                run: record.run,
                at: record.at
            )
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
