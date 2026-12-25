#if Store
    public import Cardinal
    public import Census
    public import GitHub_API
    public import ISO_9075_3
    public import SQL
    public import Time
    public import Census_Rules
    import Census_SQL
    import Git

    extension Census.Query {
        public struct Stating: Sendable {
            public let changes: [(GitHub.API.Repository.Slug, Census.Repository.Statement.Change)]
            public let placements: [Census.Placement.Change]
            public let renames: [Census.Placement.Rename]
            public let at: Time.Instant

            public init(
                _ changes: [(GitHub.API.Repository.Slug, Census.Repository.Statement.Change)],
                placing placements: [Census.Placement.Change] = [],
                renaming renames: [Census.Placement.Rename] = [],
                at: Time.Instant
            ) {
                self.changes = changes
                self.placements = placements
                self.renames = renames
                self.at = at
            }
        }
    }

    extension Census.Query.Stating {
        public init(
            _ statements: [(GitHub.API.Repository.Slug, Census.Repository.Statement)],
            placing placements: [Census.Placement] = [],
            renaming renames: [Census.Placement.Rename] = [],
            at: Time.Instant
        ) {
            self.init(statements.map { ($0.0, .init($0.1)) }, placing: placements.map(Census.Placement.Change.init), renaming: renames, at: at)
        }

        static func commits(_ row: Census.Placement.Record) -> [Swift.String] {
            (row.stated ?? []).map(\.commit.description)
        }

        static func key(_ repository: GitHub.API.Repository.Slug) -> Swift.String {
            "\(repository.owner.underlying.lowercased())/\(repository.name.underlying.lowercased())"
        }
    }

    extension Census.Query.Stating: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Swift.Result<Cardinal, Census.Repository.Statement.Refusal> {
            try Census.Query.Proceeding().run(connection)
            try Census.Placement.Turn.taking.execute(connection)
            let before = Census.Query.Inventory(try Census.Placement.Record.fetch.all(connection, maximum: Census.Bound.fleet))
            var held = before
            let departed = try Census.Query.Departures.held(connection)
            var departures = departed
            let unreadable = (before.unreadable + departed.unreadable).sorted()
            guard unreadable.isEmpty else { return .failure(.init(unreadable: unreadable)) }
            let placing = Swift.Dictionary(
                placements.map { (Self.key($0.repository), $0) },
                uniquingKeysWith: { _, last in last }
            )
            for rename in renames {
                let former = Self.key(rename.former)
                let key = Self.key(rename.repository)
                guard former != key, let row = held.rows[former] ?? departures.rows[former].map(Census.Placement.Record.init),
                    let placement = Census.Placement(row.formerly(named: rename.former.description))
                else { continue }
                held.rows[former] = nil
                departures.rows[former] = nil
                guard let existing = held.rows[key] else {
                    held.rows[key] = Census.Placement.Record(
                        Census.Placement(
                            repository: rename.repository,
                            visibility: placement.visibility,
                            archived: placement.archived,
                            description: placement.description,
                            statement: placement.statement,
                            id: placement.id
                        ),
                        at: row.at
                    )
                    continue
                }
                held.rows[key] = existing.stating(Census.Placement.Record(placement, at: row.at))
            }
            var unplaced: [Swift.String] = []
            var open: [Swift.String] = []
            var computed: [Swift.String] = []
            var unclassed: [GitHub.API.Repository.Slug] = []
            for (repository, change) in changes {
                let key = Self.key(repository)
                let base: Census.Placement
                var stated = Census.Repository.Statement()
                if let row = held.rows[key], let placement = Census.Placement(row) {
                    base = Census.Placement(
                        repository: placement.repository,
                        visibility: placing[key]?.visibility ?? placement.visibility,
                        archived: placing[key]?.archived ?? placement.archived,
                        description: placement.description,
                        id: placement.id
                    )
                    stated = placement.statement
                } else if let placed = placing[key], let visibility = placed.visibility {
                    let returned = departures.return(key).flatMap(Census.Placement.init)
                    base = Census.Placement(
                        repository: placed.repository,
                        visibility: visibility,
                        archived: placed.archived ?? returned?.archived ?? false,
                        description: returned?.description,
                        id: returned?.id
                    )
                    stated = returned?.statement ?? stated
                } else {
                    unplaced.append(repository.description)
                    continue
                }
                var statement = Census.Repository.Statement(stated, changing: change)
                statement.exceptions = statement.exceptions.map { exception in
                    if exception.at != nil { return exception }
                    let held = stated.exceptions.first { $0.kind == exception.kind && $0.issue == exception.issue && $0.who == exception.who }
                    return exception.at(held?.at ?? at)
                }
                if base.visibility == .public, change.named.contains(.names), !statement.names.isEmpty { open.append(repository.description) }
                if change.named.contains(.class), let found = statement.class, Census.Repository.Class.computed.contains(found) { computed.append(repository.description) }
                if statement.class == nil { unclassed.append(repository) }
                held.rows[key] = Census.Placement.Record(
                    Census.Placement(
                        repository: base.repository,
                        visibility: base.visibility,
                        archived: base.archived,
                        description: base.description,
                        statement: statement,
                        id: base.id
                    ),
                    at: held.rows[key]?.at ?? at
                )
            }
            guard unplaced.isEmpty else { return .failure(.init(unplaced: unplaced)) }
            guard open.isEmpty else { return .failure(.init(open: open)) }
            guard computed.isEmpty else { return .failure(.init(computed: computed)) }
            let count = Cardinal(Swift.UInt(changes.count))
            try departures.run(connection, replacing: departed)
            try Census.Query.Following(held).run(connection)
            guard !held.states(as: before) else { return .success(count) }
            try held.run(connection, replacing: before)
            for (key, row) in before.rows.sorted(by: { $0.key < $1.key }) {
                guard let held = held.rows[key], held.baseline != row.baseline || held.baselines != row.baselines else { continue }
                let now = Self.commits(held)
                try Census.Query.Proceeding().run(connection)
                for commit in Self.commits(row) where !now.contains(commit) {
                    try Census.Measure.Record.removal(of: key, at: commit).execute(connection)
                    try Census.Comparison.Result.removal(of: key, at: commit).execute(connection)
                }
                guard held.baseline != row.baseline else { continue }
                try Census.Measure.Record.where { $0.repository.eq(key) }.loaded().outside(now).delete().execute(connection)
            }
            for repository in unclassed {
                try Census.Query.Proceeding().run(connection)
                try Census.Revision.Record.unclassing(repository.description).execute(connection)
            }
            try Census.Query.Unsettling().run(connection)
            return .success(count)
        }
    }
#endif
