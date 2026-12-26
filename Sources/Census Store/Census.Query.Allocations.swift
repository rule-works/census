#if Store
    public import Cardinal
    public import GitHub_API
    public import Census
    public import ISO_9075_3
    import Git
    public import SQL
    public import Tagged
    public import Census_Rules
    import Census_SQL

    extension Census.Query {
        public struct Allocations: Sendable {
            public let repository: Census.Repository.ID?
            public let visibilities: Swift.Set<GitHub.API.Repository.Visibility>
            public let isCurrent: Swift.Bool
            public let limit: Cardinal
            public let after: Cardinal

            public init(
                repository: Census.Repository.ID? = nil,
                visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every,
                isCurrent: Swift.Bool = false,
                limit: Cardinal = Census.Allocations.bound,
                after: Cardinal = 0
            ) {
                self.repository = repository
                self.visibilities = visibilities
                self.isCurrent = isCurrent
                self.limit = Swift.min(limit, Census.Allocations.most)
                self.after = after
            }
        }
    }

    extension Census.Query.Allocations: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Census.Allocations {
            let name = repository?.underlying.lowercased()
            let visibilities = visibilities
            let run = isCurrent ? try Census.Query.Current.run(on: connection) : nil
            let limit = Swift.Int(clamping: limit)
            let after = Swift.Int(clamping: after)

            let counted = Census.Allocation.Count.Record.all
                .where { if let name { $0.repository.eq(name) } }
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
            let uncounted = Census.Allocation.Uncounted.Record.all
                .where { if let name { $0.repository.eq(name) } }
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
            let hops = Census.Hop.Count.Record.all
                .where { if let name { $0.repository.eq(name) } }
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
            let hidden = Census.Hidden.Count.Record.all
                .where { if let name { $0.repository.eq(name) } }
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
            let entries = Census.Hidden.Entry.Record.all
                .where { if let name { $0.repository.eq(name) } }
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
            let grown = Census.Allocation.Growth.Record.all
                .where { if let name { $0.repository.eq(name) } }
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
            let measured = grown.calls().where { $0.reason.eq("") }
            let unsized = grown.calls().where { $0.reason.neq("") }
            let requested = grown.requests().where { $0.reason.eq("") }
            let unmade = grown.requests().where { $0.reason.neq("") }

            let countRows = try counted.order { ($0.repository, $0.target, $0.call) }
                .limit(limit).offset(after).fetch.all(connection)
            let uncountedRows = try uncounted.order { ($0.repository, $0.reason, $0.target, $0.declaration) }
                .limit(limit).offset(after).fetch.all(connection)
            let hopRows = try hops.order { $0.repository }.limit(limit).offset(after).fetch.all(connection)
            let hiddenRows = try hidden.order { $0.repository }.limit(limit).offset(after).fetch.all(connection)
            let entryRows =
                name == nil
                ? []
                : try entries.order { ($0.lines, $0.function) }.limit(limit).offset(after).fetch.all(connection)
            let growthRows = try measured.order { ($0.superlinear.desc(), $0.growing.desc(), $0.repository, $0.target, $0.call) }
                .limit(limit).offset(after).fetch.all(connection)
            let requestRows =
                try requested
                .order { ($0.exceeds.desc(), $0.superlinear.desc(), $0.growing.desc(), $0.repository, $0.target, $0.call) }
                .limit(limit).offset(after).fetch.all(connection)
            let unsizedRows = try unsized.order { ($0.repository, $0.target, $0.call) }.limit(limit).offset(after).fetch.all(connection)
            let unmadeRows = try unmade.order { ($0.repository, $0.target, $0.call) }.limit(limit).offset(after).fetch.all(connection)

            let calls = try counted.select { ($0.repository.count(), $0.repository.count(filter: $0.held)) }.fetch.one(connection)
            let sized = try measured.select { ($0.repository.count(), $0.repository.count(filter: $0.superlinear)) }.fetch.one(connection)
            let asked =
                try requested
                .select { ($0.repository.count(), $0.repository.count(filter: $0.superlinear), $0.repository.count(filter: $0.exceeds)) }
                .fetch.one(connection)
            func cardinal(_ value: Swift.Int?) -> Cardinal { Cardinal(Swift.UInt(Swift.max(0, value ?? 0))) }
            let totals = Census.Allocations.Totals(
                counted: cardinal(calls?.0),
                held: cardinal(calls?.1),
                uncounted: try uncounted.fetch.count(connection),
                measured: cardinal(sized?.0),
                superlinear: cardinal(sized?.1),
                requests: cardinal(asked?.0),
                superlinearRequests: cardinal(asked?.1),
                exceeding: cardinal(asked?.2)
            )
            let unsizedTotal = try unsized.fetch.count(connection)
            let unmadeTotal = try unmade.fetch.count(connection)

            let reasons = try uncounted.group { ($0.repository, $0.reason) }
                .select { ($0.repository, $0.reason, $0.repository.count()) }
                .order { ($0.repository.count().desc(), $0.repository, $0.reason) }
                .limit(limit).fetch.all(connection, maximum: Census.Bound.fleet)
            let unsizedReasons = try unsized.group { ($0.repository, $0.reason) }
                .select { ($0.repository, $0.reason, $0.repository.count()) }
                .order { ($0.repository.count().desc(), $0.repository, $0.reason) }
                .limit(limit).fetch.all(connection, maximum: Census.Bound.fleet)
            let unmadeReasons = try unmade.group { ($0.repository, $0.reason) }
                .select { ($0.repository, $0.reason, $0.repository.count()) }
                .order { ($0.repository.count().desc(), $0.repository, $0.reason) }
                .limit(limit).fetch.all(connection, maximum: Census.Bound.fleet)

            let ownCalls = try counted.group { $0.repository }
                .select { ($0.repository, $0.repository.count(), $0.repository.count(filter: $0.held), $0.head.max()) }
                .fetch.all(connection, maximum: Census.Bound.fleet)
            let ownUncounted = try uncounted.group { $0.repository }
                .select { ($0.repository, $0.repository.count(), $0.head.max()) }
                .fetch.all(connection, maximum: Census.Bound.fleet)
            let names = Swift.Set(ownCalls.map(\.0)).union(ownUncounted.map(\.0))
                .sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
            let callsByName = Swift.Dictionary(ownCalls.map { ($0.0, $0) }, uniquingKeysWith: { first, _ in first })
            let uncountedByName = Swift.Dictionary(ownUncounted.map { ($0.0, $0) }, uniquingKeysWith: { first, _ in first })
            let summaries = names.map { name in
                Census.Allocations.Summary(
                    repository: .init(name),
                    head: (callsByName[name]?.3 ?? uncountedByName[name]?.2).flatMap { Git.Object.ID(rawValue: $0) },
                    counted: cardinal(callsByName[name]?.1),
                    held: cardinal(callsByName[name]?.2),
                    uncounted: cardinal(uncountedByName[name]?.1)
                )
            }

            func reason(_ row: (Swift.String, Swift.String, Swift.Int)) -> Census.Allocations.Reason {
                .init(repository: .init(row.0), reason: row.1, declarations: cardinal(row.2))
            }
            func unnamed(_ total: Cardinal, _ listed: [(Swift.String, Swift.String, Swift.Int)]) -> Cardinal {
                cardinal(Swift.Int(clamping: total) - listed.reduce(0) { $0 + $1.2 })
            }
            func left(_ total: Cardinal, _ listed: Swift.Int) -> Cardinal {
                cardinal(Swift.Int(clamping: total) - after - listed)
            }

            return Census.Allocations(
                counts: countRows.compactMap(Census.read),
                uncounted: uncountedRows.compactMap(Census.read),
                hops: hopRows.compactMap(Census.read),
                hidden: hiddenRows.compactMap(Census.Hidden.Count.init),
                entries: entryRows.compactMap(Census.read),
                growth: growthRows.compactMap { Census.Allocation.Growth($0) },
                unsized: unsizedRows.compactMap { Census.Allocation.Uncounted(unsized: $0) },
                requests: requestRows.compactMap { Census.Allocation.Growth($0) },
                unmade: unmadeRows.compactMap { Census.Allocation.Uncounted(unsized: $0) },
                totals: totals,
                repositories: summaries,
                reasons: reasons.map(reason),
                unsizedReasons: unsizedReasons.map(reason),
                unmadeReasons: unmadeReasons.map(reason),
                left: .init(
                    counts: left(totals.counted, countRows.count),
                    uncounted: left(totals.uncounted, uncountedRows.count),
                    hops: left(try hops.fetch.count(connection), hopRows.count),
                    hidden: left(try hidden.fetch.count(connection), hiddenRows.count),
                    entries: name == nil ? 0 : left(try entries.fetch.count(connection), entryRows.count),
                    growth: left(totals.measured, growthRows.count),
                    unsized: left(unsizedTotal, unsizedRows.count),
                    requests: left(totals.requests, requestRows.count),
                    unmade: left(unmadeTotal, unmadeRows.count),
                    reasons: unnamed(totals.uncounted, reasons),
                    unsizedReasons: unnamed(unsizedTotal, unsizedReasons),
                    unmadeReasons: unnamed(unmadeTotal, unmadeReasons)
                )
            )
        }
    }
#endif
