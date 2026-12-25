#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    import Product_Macro
    public import SQL
    public import Tagged

    extension Census.Query {
        @Memberwise
        public struct Succession: Sendable {
            public let run: Census.Run.ID
        }
    }

    extension Census.Query.Succession: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Finding] {
            let packages = try Census.RFC.Named.packages(of: run).fetch.all(connection, maximum: Census.Bound.run)
            let named = Swift.Set(packages.flatMap { [Census.RFC](named: .init($0.package)) })
            var links = try Census.RFC.Link.Record.all.of(named.sorted()).fetch.all(connection, maximum: Census.Bound.run).compactMap(Census.RFC.Link.init)
            var seen: Swift.Set<Census.RFC> = []
            var next = Swift.Set(links.map(\.later))
            while !next.isEmpty {
                seen.formUnion(next)
                let found = try Census.RFC.Link.Record.all.of(next.sorted()).replaced().fetch.all(connection, maximum: Census.Bound.run)
                    .compactMap(Census.RFC.Link.init)
                links += found
                next = Swift.Set(found.map(\.later)).subtracting(seen)
            }
            let succession = Census.RFC.Succession(links)
            return packages.compactMap { Census.Finding(of: .init($0.package), in: succession, answered: $0.answers) }
        }
    }
#endif
