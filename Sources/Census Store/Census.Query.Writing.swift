#if Store
    import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    import GitHub_API
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Standard_Library_Extensions
    public import Tagged

    extension Census.Query {
        public struct Writing: Sendable {
            public let reading: Census.Run.Reading
            public let existing: Census.Run.ID?

            public init(_ reading: Census.Run.Reading, into existing: Census.Run.ID?) {
                self.reading = reading
                self.existing = existing
            }
        }
    }

    extension Census.Query.Writing: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Run.Ingestion {
            try Census.Query.Proceeding().run(connection)
            let run: Census.Run
            if let existing {
                run = Census.Run(id: existing, name: reading.name, at: reading.at)
            } else {
                let lastRun = try Census.Run.Record.latest.fetch.one(connection).flatMap { $0 }
                run = Census.Run(id: .init((lastRun ?? 0) + 1), name: reading.name, at: reading.at)
            }
            let lastRevision = try Census.Revision.Record.latest.fetch.one(connection).flatMap { $0 }
            var next = (lastRevision ?? 0) + 1
            let names = Swift.Array(Swift.Set(reading.revisions.filter { !$0.revision.dirty }.map { $0.revision.repository.id.underlying }))
            var known: [Key: Int] = [:]
            try names.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.Error) in
                for (id, repository, head, reader) in try Census.Revision.Record.clean(in: Swift.Array(chunk)).fetch.all(connection, maximum: Census.Bound.fleet) {
                    known[Key(repository: .init(repository), head: head, reader: reader)] = id
                }
            }

            let apart = try Census.Query.Standing(reading).run(connection)
            var joined: [Census.Run.Member] = []
            var already = 0
            var revisions: [Census.Revision.Record] = []
            var packages: [Census.Package.Record] = []
            var dependencies: [Census.Dependency.Record] = []
            var products: [Census.Product.Record] = []
            var targets: [Census.Target.Record] = []
            var declarations: [Census.Declaration.Record] = []
            var traits: [Census.Trait.Record] = []
            var requirements: [Census.Requirement.Record] = []
            var imports: [Census.Import.Record] = []
            var failures: [Census.Failure.Record] = []
            var locks: [Census.Lock.Record] = []
            var bodies: [Census.Body.Record] = []
            var parted: [Census.Parts.Record] = []
            var copies: [Census.Copy.Record] = []
            var passages: [Census.Passage.Record] = []
            var mentions: [Census.Mention.Record] = []
            var tracked: [Census.Query.Tracking.Revision] = []
            var written: [Census.Declaration.Written] = []
            var membered: [Census.Member.Record] = []
            var extensions: [Census.Extension.Record] = []
            var uses: [Census.Member.Use.Record] = []
            var calls: [Census.Member.Call.Record] = []
            var references: [Census.Reference.Record] = []
            var resolved: [Census.Reference.Resolved.Record] = []
            var referred: [Census.Package.ID: [Census.Reference.Resolved]] = [:]
            for reference in reading.resolved { referred[reference.package, default: []].append(reference) }
            var seen: Set<Int> = []
            var completed: [Census.Revision.Record] = []
            for facts in reading.revisions {
                let key = Key(facts.revision)
                if !facts.revision.dirty, let id = known[key] {
                    if seen.insert(id).inserted {
                        already += 1
                        if apart.contains(facts.revision.repository.id.underlying.lowercased()) { continue }
                        joined.append(.init(run: run.id, revision: .init(id), repository: facts.revision.repository))
                    }
                    continue
                }
                var waiting: Int?
                if reading.pieces > 0 {
                    let pending = try Census.Revision.Record.pending(key.repository.underlying, at: key.head, reader: key.reader).fetch.one(connection)
                    guard let pending, pending.1 == "\(reading.pieces)" else {
                        throw .transaction("\(key.repository.underlying): the \(reading.pieces) pieces sent before the document are not all held")
                    }
                    waiting = pending.0
                }
                let id = waiting ?? next
                if waiting == nil { next += 1 }
                if !facts.revision.dirty { known[key] = id }
                seen.insert(id)
                let revision = Census.Revision.ID(id)
                let stands = !apart.contains(facts.revision.repository.id.underlying.lowercased())
                if stands { joined.append(.init(run: run.id, revision: revision, repository: facts.revision.repository)) }
                let stored = Census.Revision.Record(facts, id: revision)
                if waiting == nil { revisions.append(stored) } else { completed.append(stored) }
                packages += facts.packages.map { .init($0, of: facts.revision.repository.id, revision: revision) }
                dependencies += facts.dependencies.map { .init($0, revision: revision) }
                products += facts.products.map { .init($0, revision: revision) }
                let exposed = facts.exposed
                var members: [Census.Revision.Exposed: UInt] = [:]
                for member in facts.members where member.access == .public {
                    members[.init(package: member.package, target: member.target), default: 0] += 1
                }
                targets += facts.targets.map {
                    let key = Census.Revision.Exposed(package: $0.package, target: $0.name)
                    return .init($0, revision: revision, exposed: exposed.contains(key), members: Cardinal(members[key] ?? 0))
                }
                var owned: [Census.Revision.Owner: [Census.Member]] = [:]
                for member in facts.members {
                    owned[.init(package: member.package, target: member.target, path: member.owner), default: []].append(member)
                }
                let declared: [Census.Declaration.Record] = facts.declarations
                    .filter { $0.access == .public }
                    .map {
                        let key = Census.Revision.Owner(package: $0.package, target: $0.target, path: $0.path)
                        let members = owned[key] ?? []
                        return .init(
                            $0,
                            revision: revision,
                            repository: facts.revision.repository.id,
                            shape: Census.Shape.text(of: $0, members: members),
                            layout: $0.hasLayout ? $0.layout(of: members) : ""
                        )
                    }
                declarations += declared
                if !facts.revision.dirty, stands {
                    tracked.append(
                        .init(
                            repository: facts.revision.repository.id,
                            head: stored.head,
                            declarations: declared.filter(\.hasLayout),
                            failed: Swift.Set(facts.failures.map(\.package.underlying))
                        )
                    )
                }
                traits += facts.traits.map { .init($0, revision: revision) }
                requirements += facts.requirements.map { .init($0, revision: revision) }
                imports += facts.imports.map { .init($0, revision: revision) }
                locks += facts.locks.map { .init($0, revision: revision) }
                bodies += facts.bodies.map { .init($0, revision: revision) }
                parted += facts.parts.map { .init($0, revision: revision) }
                copies += [Census.Copy](copied: facts).map { .init($0, revision: revision) }
                passages += facts.passages.map { .init($0, revision: revision) }
                mentions += facts.mentions.map { .init($0, revision: revision) }
                failures += facts.failures.map { .init($0, revision: revision, repository: facts.revision.repository.id) }
                written += facts.declarations.map { .init($0, revision: revision) }
                membered += facts.members.map { .init($0, revision: revision) }
                extensions += facts.extensions.map { .init($0, revision: revision) }
                uses += [Census.Member.Use](counted: facts.uses).map { .init($0, revision: revision) }
                calls += [Census.Member.Call](counted: facts.calls).map { .init($0, revision: revision) }
                references += [Census.Reference](counted: facts.references).map { .init($0, revision: revision) }
                resolved += [Census.Reference.Resolved](counted: facts.packages.flatMap { referred[$0.id] ?? [] }).map { .init($0, revision: revision) }
            }

            try Census.Query.Proceeding().run(connection)
            if existing == nil {
                try Census.Run.Record.insertion([Census.Run.Record(run)]).execute(connection)
            } else {
                try Census.Query.Leaving(run.id, repositories: reading.revisions.map { $0.revision.repository.id.underlying }.filter { !apart.contains($0.lowercased()) }).run(connection)
            }
            try Census.Query.Storing(revisions).run(connection)
            for stored in completed { try Census.Revision.Record.completing(stored).execute(connection) }
            if let first = (revisions + completed).map(\.id).min() { try Census.Query.Stamping(from: Census.Revision.ID(first)).run(connection) }
            try Census.Query.Storing(joined).run(connection)
            try Census.Query.Storing(packages).run(connection)
            try Census.Query.Storing(dependencies).run(connection)
            try Census.Query.Storing(products).run(connection)
            try Census.Query.Storing(targets).run(connection)
            try Census.Query.Storing(declarations).run(connection)
            try Census.Query.Storing(traits).run(connection)
            try Census.Query.Storing(requirements).run(connection)
            try Census.Query.Storing(imports).run(connection)
            try Census.Query.Storing(failures).run(connection)
            try Census.Query.Storing(locks).run(connection)
            try Census.Query.Storing(bodies).run(connection)
            try Census.Query.Storing(parted).run(connection)
            try Census.Query.Storing(copies).run(connection)
            try Census.Query.Storing(passages).run(connection)
            try Census.Query.Storing(mentions).run(connection)
            try Census.Query.Storing(written).run(connection)
            try Census.Query.Storing(membered).run(connection)
            try Census.Query.Storing(extensions).run(connection)
            try Census.Query.Storing(uses).run(connection)
            try Census.Query.Storing(calls).run(connection)
            try Census.Query.Storing(references).run(connection)
            try Census.Query.Storing(resolved).run(connection)
            try Census.Query.Tracking(tracked, at: run.at).run(connection)
            return .init(run: run.id, stored: Cardinal(UInt(revisions.count + completed.count)), known: Cardinal(UInt(already)))
        }
    }
#endif
