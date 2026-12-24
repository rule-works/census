#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Usage.Row {
        @Selection
        public struct Member: SQL::SQL.Table, Equatable, Sendable {
            public let package: String
            public let target: String
            public let owner: String
            public let kind: String
            public let name: String
            public let access: String
            public let isStatic: Bool
            public let isStored: Bool
            public let passes: String
            public let file: String
            public let line: Int
        }
    }
#endif
