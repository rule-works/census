#if Store
    public import Census
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged
    public import Census_Rules
    import Census_SQL

    extension Census.Query {
        public struct Allocations: Sendable {
            public let repository: Census.Repository.ID?

            public init(repository: Census.Repository.ID? = nil) {
                self.repository = repository
            }
        }
    }

    extension Census.Query.Allocations: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Allocations {
            let name = repository?.underlying.lowercased()
            let countRows: [Census.Allocation.Count.Record]
            let uncountedRows: [Census.Allocation.Uncounted.Record]
            let hopRows: [Census.Hop.Count.Record]
            let hiddenRows: [Census.Hidden.Count.Record]
            let entryRows: [Census.Hidden.Entry.Record]
            let growthRows: [Census.Allocation.Growth.Record]
            if let name {
                countRows = try Census.Allocation.Count.Record.of(name).fetch.all(connection, maximum: Census.Bound.run)
                uncountedRows = try Census.Allocation.Uncounted.Record.of(name).fetch.all(connection, maximum: Census.Bound.run)
                hopRows = try Census.Hop.Count.Record.of(name).fetch.all(connection, maximum: Census.Bound.run)
                hiddenRows = try Census.Hidden.Count.Record.of(name).fetch.all(connection, maximum: Census.Bound.run)
                entryRows = try Census.Hidden.Entry.Record.of(name).fetch.all(connection, maximum: Census.Bound.run)
                growthRows = try Census.Allocation.Growth.Record.all.of(name).fetch.all(connection, maximum: Census.Bound.run)
            } else {
                countRows = try Census.Allocation.Count.Record.fetch.all(connection, maximum: Census.Bound.run)
                uncountedRows = try Census.Allocation.Uncounted.Record.fetch.all(connection, maximum: Census.Bound.run)
                hopRows = try Census.Hop.Count.Record.fetch.all(connection, maximum: Census.Bound.run)
                hiddenRows = try Census.Hidden.Count.Record.fetch.all(connection, maximum: Census.Bound.run)
                entryRows = []
                growthRows = try Census.Allocation.Growth.Record.fetch.all(connection, maximum: Census.Bound.run)
            }
            let counts = countRows.compactMap(Census.read)
            let uncounted = uncountedRows.compactMap(Census.read)
            func precedes(_ first: [Swift.String], _ second: [Swift.String]) -> Swift.Bool {
                for (a, b) in zip(first, second) where a != b { return a.utf8.lexicographicallyPrecedes(b.utf8) }
                return false
            }
            let order = Census.Allocation.Growth.Class.allCases
            let measured = growthRows.compactMap { Census.Allocation.Growth($0) }.sorted {
                if $0.exceeds != $1.exceeds { return $0.exceeds }
                if $0.grows != $1.grows { return order.firstIndex(of: $0.grows) ?? 0 > order.firstIndex(of: $1.grows) ?? 0 }
                return precedes([$0.repository.underlying, $0.target, $0.call], [$1.repository.underlying, $1.target, $1.call])
            }
            func left(_ rows: [Census.Allocation.Growth.Record]) -> [Census.Allocation.Uncounted] {
                rows.compactMap { Census.Allocation.Uncounted(unsized: $0) }.sorted {
                    precedes([$0.repository.underlying, $0.target, $0.declaration], [$1.repository.underlying, $1.target, $1.declaration])
                }
            }
            return Census.Allocations(
                counts: counts.sorted { precedes([$0.repository.underlying, $0.target, $0.call], [$1.repository.underlying, $1.target, $1.call]) },
                uncounted: uncounted.sorted {
                    precedes([$0.repository.underlying, $0.reason, $0.target, $0.declaration], [$1.repository.underlying, $1.reason, $1.target, $1.declaration])
                },
                hops: hopRows.compactMap(Census.read).sorted { $0.repository.underlying.utf8.lexicographicallyPrecedes($1.repository.underlying.utf8) },
                hidden: hiddenRows.compactMap(Census.Hidden.Count.init).sorted {
                    $0.repository.underlying.utf8.lexicographicallyPrecedes($1.repository.underlying.utf8)
                },
                entries: entryRows.compactMap(Census.read).sorted {
                    precedes([$0.lines.first ?? "", $0.function], [$1.lines.first ?? "", $1.function])
                },
                growth: measured.filter { $0.budget == nil },
                unsized: left(growthRows.filter { $0.budget == nil }),
                requests: measured.filter { $0.budget != nil },
                unmade: left(growthRows.filter { $0.budget != nil })
            )
        }
    }
#endif
