#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        public struct Indexing: Sendable {
            public let index: Census.RFC.Index

            public init(_ index: Census.RFC.Index) {
                self.index = index
            }
        }
    }

    extension Census.Query.Indexing: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Swift.Bool {
            try Census.Query.Proceeding().run(connection)
            let held = try Census.RFC.Link.Record.fetch.all(connection, maximum: Census.Bound.run).compactMap(Census.RFC.Link.init)
            try Census.RFC.Index.Record.upsertion(.init(at: index.at)).execute(connection)
            let read = Swift.Set(index.links)
            guard Swift.Set(held) != read else { return false }
            try Census.RFC.Link.Record.removal.execute(connection)
            try Census.Query.Inserting(read.map(Census.RFC.Link.Record.init)).run(connection)
            try Census.Query.Unsettling().run(connection)
            return true
        }
    }
#endif
