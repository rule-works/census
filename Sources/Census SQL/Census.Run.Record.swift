#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Run {
        @Table("runs")
        @Mapped(Census.Run.self)
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            @Convert(Census.Stored.run) public let id: Int
            public let name: String
            public let at: Time.Instant
        }
    }

    extension Census.Run.Record {
        public static var latest: some SQL::SQL.Statement<Int?> {
            Self.select { $0.id.max() }
        }
    }

    extension Census.Run.Record {
        public static var ordered: SQL::SQL.SelectOf<Self> {
            Self.order(by: \.id)
        }

        public static func oldest(ofNewest count: Cardinal) -> some SQL::SQL.Statement<Int> {
            Self.order { $0.id.desc() }.limit(1).offset(Swift.max(1, Int(clamping: count)) - 1).select { $0.id }
        }

        public static func identified(_ id: Census.Run.ID) -> SQL::SQL.Where<Self> {
            Self.where { $0.id.eq(id.underlying) }
        }

        public static func removal(before oldest: Census.Run.ID) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.id < oldest.underlying }.delete()
        }

        public static func removal(underivedBefore newest: Census.Run.ID) -> SQL::SQL.DeleteOf<Self> {
            Self.where { run in
                let derived: some SQL::SQL.Query.Expression<Bool> = Census.Run.Derived.where { $0.run.eq(run.id) }.exists()
                return run.id < newest.underlying && !derived
            }
            .delete()
        }
    }
#endif
