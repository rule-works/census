#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Usage.Row {
        @Selection
        public struct Declaration: SQL::SQL.Table, Equatable, Sendable {
            public let package: String
            public let target: String
            public let path: String
            public let kind: String
            public let access: String
            public let associated: String
            public let inherits: String
            public let file: String
            public let line: Int
        }
    }
#endif
