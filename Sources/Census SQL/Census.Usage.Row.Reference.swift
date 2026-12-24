#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Usage.Row {
        @Selection
        public struct Reference: SQL::SQL.Table, Equatable, Sendable {
            public let package: String
            public let target: String
            public let `from`: String
            public let type: String
            public let declaringPackage: String
            public let declaringTarget: String
        }
    }
#endif
