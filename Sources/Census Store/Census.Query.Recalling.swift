#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    import GitHub_API
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Tagged

    extension Census.Query {
        public struct Recalling: Sendable {
            public let repository: Census.Repository.ID
            public let run: Census.Run.ID?

            public init(_ repository: Census.Repository.ID, in run: Census.Run.ID? = nil) {
                self.repository = repository
                self.run = run
            }
        }
    }

    extension Census.Query.Recalling: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Run.Reading? {
            var latest = run?.underlying
            if latest == nil { latest = try Census.Run.Record.latest.fetch.one(connection).flatMap { $0 } }
            guard let number = latest,
                let held = try Census.Run.Record.identified(.init(number)).fetch.one(connection)
            else { return nil }
            let name = repository.underlying.lowercased()
            guard let found = try Census.Revision.Record.member(of: .init(number), named: name).fetch.one(connection),
                let commit = found.commit,
                let member = try Census.Run.Member.of(.init(number), revision: found.id).fetch.one(connection)
            else { return nil }
            let id = found.id
            var facts = Census.Revision.Facts(
                revision: .init(
                    repository: .init(
                        id: .init(found.repository),
                        origin: member.origin.flatMap { GitHub.API.Repository.Slug($0) },
                        organization: .init(member.organization)
                    ),
                    commit: commit,
                    dirty: found.dirty
                ),
                class: found.`class`.flatMap { Census.Repository.Class(rawValue: $0) },
                description: found.description,
                source: found.source
            )
            facts.packages = try Self.facts(Census.Package.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.dependencies = try Self.facts(Census.Dependency.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.products = try Self.facts(Census.Product.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.targets = try Self.facts(Census.Target.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.traits = try Self.facts(Census.Trait.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.requirements = try Self.facts(Census.Requirement.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.imports = try Self.facts(Census.Import.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.locks = try Self.facts(Census.Lock.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.failures = try Self.facts(Census.Failure.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.mentions = try Self.facts(Census.Mention.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.declarations = try Self.facts(Census.Declaration.Written.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.members = try Self.facts(Census.Member.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.extensions = try Self.facts(Census.Extension.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.uses = try Self.facts(Census.Member.Use.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.calls = try Self.facts(Census.Member.Call.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            facts.references = try Self.facts(Census.Reference.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            let resolved = try Self.facts(Census.Reference.Resolved.Record.of(id).fetch.all(connection, maximum: Census.Bound.source), \.fact)
            return .init(name: held.name, at: held.at, revisions: [facts], resolved: resolved)
        }

        static func facts<Record, Fact>(_ records: [Record], _ fact: (Record) -> Fact?) throws(ISO.`9075`.Error) -> [Fact] {
            var facts: [Fact] = []
            for record in records {
                guard let read = fact(record) else { throw .transaction("a stored row holds no fact: \(record)") }
                facts.append(read)
            }
            return facts
        }
    }
#endif
