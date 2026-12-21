#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Lint.Sites {
        @Table("lintSiteTallies")
        public struct Tally: SQL::SQL.Table, Equatable, Sendable {
            public let tool: String
            public let rule: String
            public let severity: String
            public let kept: Int
        }
    }
#endif
