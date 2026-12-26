#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Finding {
        // One finding of one run. A finding that a run names twice stands here twice.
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

        public func before(_ oldest: Census.Run.ID) -> Self {
            self.where { $0.run < oldest.underlying }
        }
    }
#endif
