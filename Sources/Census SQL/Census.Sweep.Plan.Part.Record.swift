#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Sweep.Plan.Part {
        @Table("sweepPlanParts")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let run: String
            public let position: Int
            public let part: String

            public init(_ part: Census.Sweep.Plan.Part, of run: String, at position: Cardinal) {
                self.run = run
                self.position = Int(clamping: position)
                self.part = part.id
            }
        }
    }
#endif

#if SQL
    extension Census.Sweep.Plan.Part.Record {
        public static var unplanned: SQL::SQL.DeleteOf<Self> {
            Self.where { part in !Census.Sweep.Plan.Record.where { $0.run.eq(part.run) }.exists() }.delete()
        }
    }
#endif
