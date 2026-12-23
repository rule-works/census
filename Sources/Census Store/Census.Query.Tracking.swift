#if Store
    import Census
    import ISO_9075_Call_Level_Interface
    import SQL
    import Time
    import Census_Rules
    import Cardinal
    import Census_SQL

    extension Census.Query {
        struct Tracking: Sendable {
            let revisions: [Census.Query.Tracking.Revision]
            let at: Time.Instant

            init(_ revisions: [Census.Query.Tracking.Revision], at: Time.Instant) {
                self.revisions = revisions
                self.at = at
            }
        }
    }

    extension Census.Query.Tracking: SQL::SQL.Transaction {
        func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) {
            for revision in revisions {
                try Census.Query.Proceeding().run(connection)
                var held: [Swift.String: Census.Declaration.Layout] = [:]
                for row in try Census.Declaration.Layout.of(revision.repository.underlying).fetch.all(connection, maximum: Census.Bound.source) {
                    held[Census.Query.Tracking.key(row)] = row
                }
                var kept: [Swift.String: Census.Declaration.Layout] = [:]
                for (named, row) in held where revision.failed.contains(row.package) {
                    kept[named] = Census.Query.Tracking.unread(row, head: revision.head)
                }
                for declaration in revision.declarations {
                    let named = Census.Query.Tracking.key(declaration)
                    guard kept[named] == nil else { continue }
                    kept[named] = Census.Query.Tracking.next(held[named], declaration, repository: revision.repository, head: revision.head, at: at)
                }
                try Census.Declaration.Layout.removal(of: revision.repository.underlying).execute(connection)
                try Census.Query.Storing(kept.values.sorted { $0.path.utf8.lexicographicallyPrecedes($1.path.utf8) }).run(connection)
            }
        }
    }

    extension Census.Query.Tracking {
        static func key(_ layout: Census.Declaration.Layout) -> Swift.String {
            "\(layout.package)\u{0}\(layout.path)\u{0}\(layout.requirements)"
        }

        static func key(_ declaration: Census.Declaration.Record) -> Swift.String {
            "\(declaration.package)\u{0}\(declaration.path)\u{0}\(declaration.requirements)"
        }

        static func unread(_ held: Census.Declaration.Layout, head: Swift.String) -> Census.Declaration.Layout {
            .init(
                repository: held.repository,
                package: held.package,
                path: held.path,
                requirements: held.requirements,
                layout: held.layout,
                isFrozen: held.isFrozen,
                head: head,
                heads: Cardinal(Swift.UInt(Swift.max(0, held.head == head ? held.heads : held.heads + 1))),
                since: held.since
            )
        }

        static func next(
            _ held: Census.Declaration.Layout?,
            _ declaration: Census.Declaration.Record,
            repository: Census.Repository.ID,
            head: Swift.String,
            at: Time.Instant
        ) -> Census.Declaration.Layout {
            func layout(_ layout: Swift.String, frozen: Swift.Bool, heads: Swift.Int, since: Time.Instant) -> Census.Declaration.Layout {
                .init(
                    repository: repository.underlying,
                    package: declaration.package,
                    path: declaration.path,
                    requirements: declaration.requirements,
                    layout: layout,
                    isFrozen: frozen,
                    head: head,
                    heads: Cardinal(Swift.UInt(Swift.max(0, heads))),
                    since: since
                )
            }
            guard let held else { return layout(declaration.layout, frozen: declaration.isFrozen, heads: 1, since: at) }
            if held.layout == declaration.layout {
                let heads = held.head == head ? held.heads : held.heads + 1
                return layout(held.layout, frozen: declaration.isFrozen, heads: heads, since: held.since)
            }
            if held.isFrozen && declaration.isFrozen {
                return layout(held.layout, frozen: true, heads: held.heads, since: held.since)
            }
            return layout(declaration.layout, frozen: declaration.isFrozen, heads: 1, since: at)
        }
    }
#endif
