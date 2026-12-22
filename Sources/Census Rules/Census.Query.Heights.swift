#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Heights: Sendable {
            public let run: Census.Run.ID

            public init(of run: Census.Run.ID) {
                self.run = run
            }
        }
    }

    extension Census.Query.Heights: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Package.ID: Swift.Int] {
            let taken = try Census.Query.Taken(of: run).run(connection)
            var heights: [Census.Package.ID: Swift.Int] = [:]
            for (package, height) in [Swift.String: Swift.Int](heights: Swift.Array(taken.packages), over: taken.out) {
                heights[Census.Package.ID(package)] = height
            }
            return heights
        }
    }
#endif
