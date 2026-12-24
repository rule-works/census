#if Store
    public import GitHub_API
    import Product_Macro
    public import Tagged
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        @Memberwise
        public struct Signals: Sendable {
            public let repository: Census.Repository.ID?
            @Default(Swift.Set<GitHub.API.Repository.Visibility>.every) public let visibilities: Swift.Set<GitHub.API.Repository.Visibility>
            @Default(false) public let isCurrent: Swift.Bool
        }
    }

    extension Census.Query.Signals: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Signal.Found] {
            let visibilities = visibilities
            let run = isCurrent ? try Census.Query.Current.run(on: connection) : nil
            let name = repository?.underlying.lowercased()
            let rows = try Census.Signal.Record.all
                .where { if let name { $0.repository.eq(name) } }
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                .fetch.all(connection, maximum: Census.Bound.fleet)
            let place = Swift.Dictionary(uniqueKeysWithValues: Census.Signal.allCases.enumerated().map { ($1, $0) })
            return rows.compactMap(Census.Signal.Found.init).sorted { first, second in
                if first.repository != second.repository { return first.repository.underlying < second.repository.underlying }
                if first.kind != second.kind { return first.kind.rawValue < second.kind.rawValue }
                return (place[first.signal] ?? 0) < (place[second.signal] ?? 0)
            }
        }
    }
#endif
