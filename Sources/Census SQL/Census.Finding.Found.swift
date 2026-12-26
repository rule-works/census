#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Finding {
        @Table("runFindings")
        public struct Found: SQL::SQL.Table, Equatable, Sendable {
            public let run: Int
            public let finding: Int

            public init(_ finding: Int, in run: Census.Run.ID) {
                self.run = run.underlying
                self.finding = finding
            }
        }
    }

    extension SQL::SQL.Where where From == Census.Finding.Found {
        public func of(_ run: Census.Run.ID) -> Self {
            self.where { $0.run.eq(run.underlying) }
        }

        public func of(_ rules: [Census.Rule]) -> Self {
            let named = rules.map(\.rawValue)
            return self.where { $0.finding.in(Census.Finding.Stored.where { $0.rule.in(named) }.select { $0.id }) }
        }

        public func before(_ oldest: Census.Run.ID) -> Self {
            self.where { $0.run < oldest.underlying }
        }
    }
#endif
