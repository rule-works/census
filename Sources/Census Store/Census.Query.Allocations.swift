#if Store
    public import GitHub_API
    public import Census
    public import ISO_9075_Call_Level_Interface
    import Product_Macro
    public import SQL
    public import Tagged
    public import Census_Rules
    import Census_SQL

    extension Census.Query {
        @Memberwise
        public struct Allocations: Sendable {
            @Default(nil) public let repository: Census.Repository.ID?
            @Default(Swift.Set<GitHub.API.Repository.Visibility>.every) public let visibilities: Swift.Set<GitHub.API.Repository.Visibility>
            @Default(false) public let isCurrent: Swift.Bool
        }
    }

    extension Census.Query.Allocations: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Allocations {
            let name = repository?.underlying.lowercased()
            let visibilities = visibilities
            let run = isCurrent ? try Census.Query.Current.run(on: connection) : nil
            let countRows = try Census.Allocation.Count.Record.all
                .where { if let name { $0.repository.eq(name) } }
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                .fetch.all(connection, maximum: Census.Bound.run)
            let uncountedRows = try Census.Allocation.Uncounted.Record.all
                .where { if let name { $0.repository.eq(name) } }
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                .fetch.all(connection, maximum: Census.Bound.run)
            let hopRows = try Census.Hop.Count.Record.all
                .where { if let name { $0.repository.eq(name) } }
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                .fetch.all(connection, maximum: Census.Bound.run)
            let hiddenRows = try Census.Hidden.Count.Record.all
                .where { if let name { $0.repository.eq(name) } }
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                .fetch.all(connection, maximum: Census.Bound.run)
            let growthRows = try Census.Allocation.Growth.Record.all
                .where { if let name { $0.repository.eq(name) } }
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                .fetch.all(connection, maximum: Census.Bound.run)
            let entryRows =
                name == nil
                ? []
                : try Census.Hidden.Entry.Record.all
                    .where { if let name { $0.repository.eq(name) } }
                    .where { if let run { $0.repository.held(in: run) } }
                    .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                    .fetch.all(connection, maximum: Census.Bound.run)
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
