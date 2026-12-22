#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged
    public import Time

    extension Census.Finding.Level {
        @Table("runLevels")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let run: Int
            public let repository: String
            public let rule: String
            public let findings: Int
            public let exceptions: Int

            public init(run: Census.Run.ID, repository: String, rule: Census.Rule, findings: Cardinal, exceptions: Cardinal) {
                self.run = run.underlying
                self.repository = repository
                self.rule = rule.rawValue
                self.findings = Int(clamping: findings)
                self.exceptions = Int(clamping: exceptions)
            }
        }
    }

    extension Census.Finding.Level.Record {
        public static func of(_ repository: Census.Repository.ID, in runs: [Int]) -> SQL::SQL.Where<Self> {
            let lowered = repository.underlying.lowercased()
            return Self.where { $0.repository.eq(lowered) && $0.run.in(runs) }
        }

        public static func removal(of run: Census.Run.ID) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.run.eq(run.underlying) }.delete()
        }

        public static func removal(before oldest: Census.Run.ID) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.run < oldest.underlying }.delete()
        }

        public static var removal: SQL::SQL.DeleteOf<Self> {
            Self.delete()
        }

        public static func counted(of repository: Census.Repository.ID, limit: Cardinal) -> some SQL::SQL.Statement<(Int, Time.Instant)> {
            let lowered = repository.underlying.lowercased()
            return Census.Height.Record
                .join(Census.Run.Record.all) { h, r in r.id.eq(h.run) }
                .where { h, _ in h.package.lower().eq(lowered) }
                .order { h, _ in h.run.desc() }
                .limit(Int(clamping: limit))
                .select { h, r in (h.run, r.at) }
        }
    }
#endif
