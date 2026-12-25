#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Usage: Sendable {
            public let run: Census.Run.ID
            public let index: Census.Usage.Index

            public init(of run: Census.Run.ID, from index: Census.Usage.Index = .init()) {
                self.run = run
                self.index = index
            }
        }
    }

    extension Census.Query.Usage: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Usage.Index {
            var index = self.index
            let revisions = try Census.Revision.Record.members(of: run).fetch.all(connection, maximum: Census.Bound.run)
            let failed = Swift.Set(try Census.Failure.Record.failed(in: run).fetch.all(connection, maximum: Census.Bound.run))
            let hidden = Swift.Set(try Census.Placement.Record.unnamed.fetch.all(connection, maximum: Census.Bound.run))
            for (id, repository, head, _, _, isDirty) in revisions {
                let revision = Census.Usage.Index.Revision(id: .init(id), repository: .init(repository), head: head, isDirty: isDirty)
                if !index.holds(revision) { index.keep(try Census.Query.Using(revision: revision.id).run(connection), of: revision) }
            }
            index.judge(
                revisions.map { id, repository, _, stated, reader, _ in
                    let organization = repository.lowercased().split(separator: "/").first.map(Swift.String.init) ?? ""
                    let held = stated.flatMap(Census.Repository.Class.init(rawValue:))
                    return Census.Usage.Repository(
                        id: .init(repository),
                        class: held,
                        isRead: reader == Census.Revision.Facts.version.underlying && !failed.contains(id),
                        isFork: held == .fork || organization == "rule-forks",
                        isPublic: !hidden.contains(repository.lowercased())
                    )
                },
                taking: try Census.Query.Traits(of: run).run(connection)
            )
            return index
        }
    }
#endif
