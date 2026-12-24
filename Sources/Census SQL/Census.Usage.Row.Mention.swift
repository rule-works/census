#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Usage.Row {
        @Selection
        public struct Mention: SQL::SQL.Table, Equatable, Sendable {
            public let package: String
            public let target: String
            public let `from`: String
            public let chain: String
        }
    }
#endif
