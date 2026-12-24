#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Usage.Row {
        @Selection
        public struct Target: SQL::SQL.Table, Equatable, Sendable {
            public let package: String
            public let name: String
            public let kind: String
        }
    }
#endif
