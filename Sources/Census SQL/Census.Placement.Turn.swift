#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Placement {
        @Table("placementTurns")
        public struct Turn: SQL::SQL.Table, Equatable, Sendable {
            public let id: Int
            public let taken: Int
        }
    }

    extension Census.Placement.Turn {
        public static var taking: SQL::SQL.UpdateOf<Self> {
            Self.where { $0.id.eq(1) }.update { $0.taken += 1 }
        }
    }
#endif
