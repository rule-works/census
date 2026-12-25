#if Store
    public import Census
    public import Census_Rules
    import GitHub_API
    import Census_SQL
    public import ISO_9075_3
    public import SQL
    import Tagged

    extension Census.Query {
        public struct Following: Sendable {
            public let inventory: Census.Query.Inventory

            public init(_ inventory: Census.Query.Inventory) {
                self.inventory = inventory
            }
        }
    }

    extension Census.Query.Following: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) {
            let renamed = renamed()
            let former = renamed.flatMap(\.former)
            guard !former.isEmpty else { return }
            try Census.Query.Proceeding().run(connection)
            let interfaces = Census.Interface.Record.held(under: former)
            let interfaced = Swift.Set(try interfaces.fetch.all(connection, maximum: Census.Bound.fleet))
            let tags = Census.Interface.Tag.Record.held(under: former)
            let tagged = Swift.Set(try tags.fetch.all(connection, maximum: Census.Bound.fleet))
            for table in Census.Query.Following.Table.all {
                try Census.Query.Following.Moving(table: table, renamed: renamed).run(connection)
            }
            for repository in renamed where repository.former.contains(where: { interfaced.contains($0) || tagged.contains($0) }) {
                try Census.Query.Proceeding().run(connection)
                let (current, former) = (repository.current, repository.former)
                let names = [current] + former
                let interface = Census.Interface.Record.newest(of: names)
                if let kept = try interface.fetch.one(connection)?.repository {
                    let others = names.filter { $0 != kept }
                    try Census.Interface.Record.removal(ofAll: others).execute(connection)
                    try Census.Interface.Symbol.Record.removal(ofAll: others).execute(connection)
                    try Census.Interface.Record.renaming([kept], to: current).execute(connection)
                    try Census.Interface.Symbol.Record.renaming([kept], to: current).execute(connection)
                    try Census.Interface.Shift.Record.renaming(former, to: current).execute(connection)
                }
                let tag = Census.Interface.Tag.Record.newest(of: names)
                if let kept = try tag.fetch.one(connection)?.repository {
                    let others = names.filter { $0 != kept }
                    try Census.Interface.Tag.Record.removal(ofAll: others).execute(connection)
                    try Census.Interface.Tag.Entry.removal(ofAll: others).execute(connection)
                    try Census.Interface.Tag.Record.renaming([kept], to: current).execute(connection)
                    try Census.Interface.Tag.Entry.renaming([kept], to: current).execute(connection)
                }
            }
        }

        func renamed() -> [Census.Query.Following.Renamed] {
            let held = Swift.Set(inventory.rows.keys.map { $0.lowercased() })
            return inventory.rows.sorted { $0.key < $1.key }.compactMap { key, row in
                guard let placement = Census.Placement(row) else { return nil }
                let former = placement.statement.former.map { $0.lowercased() }.filter { !held.contains($0) }
                return former.isEmpty ? nil : .init(current: key.lowercased(), spelled: placement.repository.description, former: former)
            }
        }
    }
#endif
