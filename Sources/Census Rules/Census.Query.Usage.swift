#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Usage: Sendable {
            public let run: Census.Run.ID

            public init(of run: Census.Run.ID) {
                self.run = run
            }
        }
    }

    extension Census.Query.Usage: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Usage {
            let revisions = try Census.Revision.Record.members(of: run).fetch.all(connection, maximum: Census.Bound.run)
            let failed = Swift.Set(try Census.Failure.Record.failed(in: run).fetch.all(connection, maximum: Census.Bound.run))
            let hidden = Swift.Set(try Census.Placement.Record.unnamed.fetch.all(connection, maximum: Census.Bound.run))
            var declarations: [Census.Declaration] = []
            var members: [Census.Member] = []
            var targets: [Census.Target] = []
            var extensions: [Census.Extension] = []
            var uses: [Census.Member.Use] = []
            var calls: [Census.Member.Call] = []
            var references: [Census.Reference.Resolved] = []
            var written: [Census.Reference] = []
            for (revision, _, _, _) in revisions {
                declarations += try Census.Declaration.Written.of(revision).fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
                members += try Census.Member.Record.of(revision).fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
                targets += try Census.Target.Record.of(revision).fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
                extensions += try Census.Extension.Record.of(revision).fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
                uses += try Census.Member.Use.Record.of(revision).fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
                calls += try Census.Member.Call.Record.of(revision).fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
                references += try Census.Reference.Resolved.Record.of(revision).fetch.all(connection, maximum: Census.Bound.run)
                    .compactMap(\.fact)
                written += try Census.Reference.Record.of(revision).fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
            }
            let repositories = revisions.map { revision, repository, stated, reader in
                let organization = repository.lowercased().split(separator: "/").first.map(Swift.String.init) ?? ""
                let held = stated.flatMap(Census.Repository.Class.init(rawValue:))
                return Census.Usage.Repository(
                    id: .init(repository),
                    class: held,
                    isRead: reader == Census.Revision.Facts.version.underlying && !failed.contains(revision),
                    isNamed: held != .fork && organization != "rule-forks" && !hidden.contains(repository.lowercased())
                )
            }
            return .init(
                repositories: repositories,
                traits: try Census.Query.Traits(of: run).run(connection),
                targets: targets,
                declarations: declarations,
                members: members,
                extensions: extensions,
                uses: uses,
                calls: calls,
                references: references,
                written: written
            )
        }
    }
#endif
