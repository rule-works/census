#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Namesake {
        @Table("nestedTypes")
        public struct Nested: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let repository: String
            public let path: String
            public let kind: String
            public let shape: String
            public let concept: String
        }
    }
#endif
