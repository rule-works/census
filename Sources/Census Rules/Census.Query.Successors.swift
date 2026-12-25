#if Rules
    import Census
    import Census_SQL
    import ISO_9075_3
    import SQL

    extension Census.Query {
        struct Successors: Sendable {
            let documents: Swift.Set<Census.RFC>

            init(of documents: Swift.Set<Census.RFC>) {
                self.documents = documents
            }
        }
    }

    extension Census.Query.Successors: SQL::SQL.Transaction {
        func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Census.RFC.Succession {
            var links = try Census.RFC.Link.Record.all.of(documents.sorted()).fetch.all(connection, maximum: Census.Bound.run).compactMap(Census.RFC.Link.init)
            var seen: Swift.Set<Census.RFC> = []
            var next = Swift.Set(links.map(\.later))
            while !next.isEmpty {
                seen.formUnion(next)
                let found = try Census.RFC.Link.Record.all.of(next.sorted()).replaced().fetch.all(connection, maximum: Census.Bound.run)
                    .compactMap(Census.RFC.Link.init)
                links += found
                next = Swift.Set(found.map(\.later)).subtracting(seen)
            }
            return .init(links)
        }
    }
#endif
