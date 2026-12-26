#if Store
    public import Cardinal
    public import Census
    public import ISO_9075_3
    public import SQL
    public import Census_Rules
    import Census_SQL
    import GitHub_API
    import Time

    extension Census.Query {
        public struct Placing: Sendable {
            public let listing: Census.Placement.Listing

            public init(_ listing: Census.Placement.Listing) {
                self.listing = listing
            }
        }
    }

    extension Census.Query.Placing: SQL::SQL.Transaction {
        public func run(
            _ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable
        ) throws(ISO.`9075`.`3`.Error) -> Swift.Result<Cardinal, Census.Repository.Statement.Refusal> {
            try Census.Query.Proceeding().run(connection)
            try Census.Placement.Turn.taking.execute(connection)
            let before = Census.Query.Inventory(try Census.Placement.Record.fetch.all(connection, maximum: Census.Bound.fleet))
            var held = before
            let departed = try Census.Query.Departures.held(connection)
            var departures = departed
            let unreadable = (before.unreadable + departed.unreadable).sorted()
            guard unreadable.isEmpty else { return .failure(.init(unreadable: unreadable)) }
            let named = Swift.Set(listing.owners.map { $0.underlying.lowercased() })
            var numbered: [Swift.Int: Swift.String] = [:]
            for (key, row) in held.rows { if let id = row.id { numbered[id] = key } }
            for (key, row) in departures.rows { if let id = row.id, numbered[id] == nil { numbered[id] = key } }
            var listed: [Swift.String: Census.Placement.Record] = [:]
            var fresh: Swift.Set<Swift.String> = []
            for placement in listing.placements {
                let row = Census.Placement.Record(placement, at: listing.at)
                let key = Census.Query.Inventory.key(row)
                if let newer = Self.newer(than: listing.at, at: key, id: row.id, held, departures) {
                    if let kept = held.rows[newer] { listed[newer] = kept }
                    continue
                }
                let returned = departures.return(key)
                if let prior = held.rows[key] ?? returned {
                    listed[key] = row.stating(prior)
                } else if let id = row.id, let former = numbered[id], former != key,
                    let prior = held.rows[former] ?? departures.rows[former].map(Census.Placement.Record.init),
                    Census.Placement(prior) != nil
                {
                    listed[key] = row.stating(prior.formerly(named: "\(prior.owner)/\(prior.name)"))
                    held.rows[former] = nil
                    departures.rows[former] = nil
                } else {
                    listed[key] = row
                    fresh.insert(key)
                }
            }
            let gone = Swift.Set(listing.gone.map { $0.underlying.lowercased() })
            let unread = Swift.Set(listing.unread.map { $0.underlying.lowercased() })
            var moved: [Swift.String: (key: Swift.String, row: Census.Placement.Record)] = [:]
            for (key, row) in held.rows
            where (listing.complete && named.contains(row.owner) && !unread.contains(row.owner) || gone.contains(row.owner))
                && listed[key] == nil && row.at <= listing.at
            {
                moved[row.name.lowercased()] = moved[row.name.lowercased()] == nil ? (key, row) : nil
                held.rows[key] = nil
                departures.rows[key] = .init(row, gone: listing.at)
            }
            for (key, row) in listed {
                if fresh.contains(key), let from = moved[row.name.lowercased()], row.id == nil || from.row.id == nil || row.id == from.row.id {
                    held.rows[key] = row.stating(from.row)
                    departures.rows[from.key] = nil
                } else {
                    held.rows[key] = row
                }
            }
            if listing.public || !unread.isEmpty {
                let owners = Swift.Set(listed.values.map(\.owner)).filter { listing.public || unread.contains($0) }
                for (key, row) in held.rows
                where listed[key] == nil && row.at <= listing.at && owners.contains(row.owner) && Census.Placement(row)?.visibility == .public {
                    held.rows[key] = row.hidden(at: listing.at)
                }
            }
            let count = Cardinal(Swift.UInt(listed.count))
            try departures.run(connection, replacing: departed)
            try Census.Query.Following(held).run(connection)
            guard !held.states(as: before) else { return .success(count) }
            try held.run(connection, replacing: before)
            try Census.Query.Unsettling().run(connection)
            return .success(count)
        }
    }

    extension Census.Query.Placing {
        static func newer(
            than at: Time.Instant,
            at key: Swift.String,
            id: Swift.Int?,
            _ held: Census.Query.Inventory,
            _ departures: Census.Query.Departures
        ) -> Swift.String? {
            if let row = held.rows[key], row.at > at { return key }
            if let row = departures.rows[key], row.reason != nil, row.gone > at { return key }
            guard let id else { return nil }
            return held.rows.first { $0.value.id == id && $0.value.at > at }?.key
                ?? departures.rows.first { $0.value.id == id && $0.value.reason != nil && $0.value.gone > at }?.key
        }
    }
#endif
