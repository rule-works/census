#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import GitHub_API
    public import ISO_9075_3
    public import SQL
    import Tagged
    public import Time

    extension Census.Query {
        public struct Noticing: Sendable {
            public let event: GitHub.API.Webhook.Repository
            public let answer: Census.Placement.Answer
            public let owners: Swift.Set<Swift.String>
            public let at: Time.Instant

            public init(
                _ event: GitHub.API.Webhook.Repository,
                answered answer: Census.Placement.Answer,
                owners: [GitHub.API.Owner.Login],
                at: Time.Instant
            ) {
                self.event = event
                self.answer = answer
                self.owners = Swift.Set(owners.map { $0.underlying.lowercased() })
                self.at = at
            }
        }
    }

    extension Census.Query.Noticing: SQL::SQL.Transaction {
        public func run(
            _ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable
        ) throws(ISO.`9075`.`3`.Error) -> Swift.Result<Swift.Bool, Census.Repository.Statement.Refusal> {
            guard holds(event.slug) || event.former.map(holds) == true else { return .success(false) }
            try Census.Query.Proceeding().run(connection)
            try Census.Placement.Turn.taking.execute(connection)
            let before = Census.Query.Inventory(try Census.Placement.Record.fetch.all(connection, maximum: Census.Bound.fleet))
            let departed = try Census.Query.Departures.held(connection)
            let unreadable = (before.unreadable + departed.unreadable).sorted()
            guard unreadable.isEmpty else { return .failure(.init(unreadable: unreadable)) }
            var held = before
            var departures = departed
            settle(&held, &departures)
            let left = departures.rows != departed.rows
            try departures.run(connection, replacing: departed)
            try Census.Query.Following(held).run(connection)
            guard !held.states(as: before) else { return .success(left) }
            try held.run(connection, replacing: before)
            try Census.Query.Unsettling().run(connection)
            return .success(true)
        }
    }

    extension Census.Query.Noticing {
        func holds(_ repository: GitHub.API.Repository.Slug) -> Swift.Bool { owners.contains(repository.owner.underlying.lowercased()) }

        func settle(_ held: inout Census.Query.Inventory, _ departures: inout Census.Query.Departures) {
            let key = self.key(in: held)
            switch answer {
            case .found(let placement) where holds(placement.repository):
                place(placement, from: key, &held, &departures)

            case .found:
                leave(.transferred, from: key, &held, &departures)

            case .missing where event.action == .deleted:
                leave(.deleted, from: key, &held, &departures)

            case .missing:
                unread(from: key, &held, &departures)

            case .unknown:
                if let key, event.visibility != .public { hide(key, &held) }
            }
        }

        func key(in held: Census.Query.Inventory) -> Swift.String? {
            let id = Swift.Int(clamping: event.id.underlying)
            if let found = held.rows.first(where: { $0.value.id == id }) { return found.key }
            return [event.slug, event.former].compactMap { $0 }.map(Census.Query.Stating.key).first { held.rows[$0].map { $0.id == nil } == true }
        }

        func departure(in departures: Census.Query.Departures) -> Swift.String? {
            let id = Swift.Int(clamping: event.id.underlying)
            return departures.rows.first { $0.value.id == id }?.key
        }

        func place(
            _ placement: Census.Placement,
            from key: Swift.String?,
            _ held: inout Census.Query.Inventory,
            _ departures: inout Census.Query.Departures
        ) {
            let row = Census.Placement.Record(placement, at: at)
            let target = Census.Query.Inventory.key(row)
            let gone = key == nil ? departure(in: departures) : nil
            let prior = key.flatMap { held.rows[$0] } ?? gone.flatMap { departures.rows[$0] }.map(Census.Placement.Record.init)
            if let key { held.rows[key] = nil }
            if let gone { departures.rows[gone] = nil }
            if let other = held.rows[target] { departures.rows[target] = .init(other, gone: at) }
            guard let prior else {
                held.rows[target] = row
                return
            }
            let renamed = Census.Query.Inventory.key(prior) != target
            held.rows[target] = row.stating(renamed ? prior.formerly(named: "\(prior.owner)/\(prior.name)") : prior)
        }

        func leave(
            _ exit: Census.Placement.Exit,
            from key: Swift.String?,
            _ held: inout Census.Query.Inventory,
            _ departures: inout Census.Query.Departures
        ) {
            if let key, let row = held.rows[key] {
                held.rows[key] = nil
                departures.rows[key] = .init(row, gone: at, reason: exit)
            } else if let gone = departure(in: departures), let row = departures.rows[gone] {
                guard row.reason != exit.rawValue, row.reason != Census.Placement.Exit.deleted.rawValue else { return }
                departures.rows[gone] = .init(.init(row), gone: row.gone, reason: exit)
            } else if exit == .deleted {
                let row = Census.Placement.Record(Census.Placement(event), at: at)
                let name = Census.Query.Inventory.key(row)
                if departures.rows[name] == nil { departures.rows[name] = .init(row, gone: at, reason: exit) }
            }
        }

        func unread(
            from key: Swift.String?,
            _ held: inout Census.Query.Inventory,
            _ departures: inout Census.Query.Departures
        ) {
            if let key {
                hide(key, &held)
                guard let former = event.former, Census.Query.Stating.key(former) == key, let row = held.rows[key], let now = Census.Placement(row) else { return }
                guard holds(event.slug) else { return leave(.transferred, from: key, &held, &departures) }
                let moved = Census.Placement(repository: event.slug, visibility: now.visibility, archived: now.archived, description: now.description, id: now.id)
                return place(moved, from: key, &held, &departures)
            }
            guard event.visibility != .public, holds(event.slug) else { return }
            if let gone = departure(in: departures), departures.rows[gone]?.reason == Census.Placement.Exit.deleted.rawValue { return }
            place(Census.Placement(event), from: nil, &held, &departures)
        }

        func hide(_ key: Swift.String, _ held: inout Census.Query.Inventory) {
            guard let row = held.rows[key], Census.Placement(row)?.visibility == .public else { return }
            held.rows[key] = row.hidden(at: at)
        }
    }
#endif
