#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Sweep.Plan.Part {
        @Table("sweepPlanRepositories")
        public struct Repository: SQL::SQL.Table, Equatable, Sendable {
            public let run: String
            public let position: Int
            public let place: Int
            public let repository: String

            public init(_ repository: Census.Repository.ID, of run: String, in position: Cardinal, at place: Cardinal) {
                self.run = run
                self.position = Int(clamping: position)
                self.place = Int(clamping: place)
                self.repository = repository.underlying
            }
        }
    }
#endif

#if SQL
    extension Census.Sweep.Plan.Part.Repository {
        public static var unplanned: SQL::SQL.DeleteOf<Self> {
            Self.where { part in !Census.Sweep.Plan.Record.where { $0.run.eq(part.run) }.exists() }.delete()
        }
    }
#endif
