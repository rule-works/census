#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Usage.Row {
        @Selection
        public struct Extension: SQL::SQL.Table, Equatable, Sendable {
            public let package: String
            public let target: String
            public let extended: String
            public let conformances: String
        }
    }
#endif
