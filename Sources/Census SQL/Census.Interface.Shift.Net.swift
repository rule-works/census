#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Interface.Shift {
        @Selection
        public struct Net: Equatable, Sendable {
            public let module: String
            public let kind: String
            public let name: String
            public let declaration: String
            public let count: Int
        }
    }
#endif
