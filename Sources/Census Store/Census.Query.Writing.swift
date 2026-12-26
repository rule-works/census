#if Store
    import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    import GitHub_API
    public import ISO_9075_3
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
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Census.Run.Ingestion {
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
            try names.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                for (id, repository, head, reader) in try Census.Revision.Record.clean(in: Swift.Array(chunk)).fetch.all(connection, maximum: Census.Bound.fleet) {
                    known[Key(repository: .init(repository), head: head, reader: reader)] = id
                }
            }

            let apart = try Census.Query.Standing(reading).run(connection)
            var joined: [Census.Run.Member] = []
            var already = 0
            var fresh: [Fresh] = []
            var referred: [Census.Package.ID: [Census.Reference.Resolved]] = [:]
            for reference in reading.resolved { referred[reference.package, default: []].append(reference) }
            var seen: Set<Int> = []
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
                fresh.append(.init(facts: facts, revision: revision, stands: stands, waits: waiting != nil))
            }

            try Census.Query.Proceeding().run(connection)
            if existing == nil {
                try Census.Run.Record.insertion([Census.Run.Record(run)]).execute(connection)
            } else {
                try Census.Query.Leaving(run.id, repositories: reading.revisions.map { $0.revision.repository.id.underlying }.filter { !apart.contains($0.lowercased()) }).run(connection)
            }
            try Self.store(fresh.filter { !$0.waits }, on: connection) {
                [$0]
            } as: {
                Census.Revision.Record($0.facts, id: $1)
            }
            for new in fresh where new.waits { try Census.Revision.Record.completing(.init(new.facts, id: new.revision)).execute(connection) }
            if let first = fresh.map(\.revision.underlying).min() { try Census.Query.Stamping(from: .init(first)).run(connection) }
            try Census.Query.Storing(joined).run(connection)
            try Self.store(fresh, on: connection) { fresh in
                fresh.facts.packages.map { ($0, fresh.facts.revision.repository.id) }
            } as: {
                Census.Package.Record($0.0, of: $0.1, revision: $1)
            }
            try Self.store(fresh, on: connection, \.facts.dependencies) { Census.Dependency.Record($0, revision: $1) }
            try Self.store(fresh, on: connection, \.facts.products) { Census.Product.Record($0, revision: $1) }
            for new in fresh { try Census.Query.Storing([Census.Target.Record](new)).run(connection) }
            var tracked: [Census.Query.Tracking.Revision] = []
            for new in fresh {
                let declared = [Census.Declaration.Record](new)
                try Census.Query.Storing(declared).run(connection)
                if let revision = Census.Query.Tracking.Revision(new, declaring: declared) { tracked.append(revision) }
            }
            try Self.store(fresh, on: connection, \.facts.traits) { Census.Trait.Record($0, revision: $1) }
            try Self.store(fresh, on: connection, \.facts.requirements) { Census.Requirement.Record($0, revision: $1) }
            try Self.store(fresh, on: connection, \.facts.imports) { Census.Import.Record($0, revision: $1) }
            try Self.store(fresh, on: connection) { fresh in
                fresh.facts.failures.map { ($0, fresh.facts.revision.repository.id) }
            } as: {
                Census.Failure.Record($0.0, revision: $1, repository: $0.1)
            }
            try Self.store(fresh, on: connection, \.facts.locks) { Census.Lock.Record($0, revision: $1) }
            try Self.store(fresh, on: connection, \.facts.bodies) { Census.Body.Record($0, revision: $1) }
            try Self.store(fresh, on: connection, \.facts.parts) { Census.Parts.Record($0, revision: $1) }
            try Self.store(fresh, on: connection) {
                [Census.Copy](copied: $0.facts)
            } as: {
                Census.Copy.Record($0, revision: $1)
            }
            try Self.store(fresh, on: connection, \.facts.passages) { Census.Passage.Record($0, revision: $1) }
            for new in fresh { try Census.Query.Mentioning(new.facts.mentions, in: new.revision).run(connection) }
            try Self.store(fresh, on: connection, \.facts.declarations) { Census.Declaration.Written($0, revision: $1) }
            try Self.store(fresh, on: connection, \.facts.members) { Census.Member.Record($0, revision: $1) }
            try Self.store(fresh, on: connection, \.facts.extensions) { Census.Extension.Record($0, revision: $1) }
            try Self.store(fresh, on: connection) {
                [Census.Member.Use](counted: $0.facts.uses)
            } as: {
                Census.Member.Use.Record($0, revision: $1)
            }
            try Self.store(fresh, on: connection) { fresh in
                fresh.facts.calls.map { Census.Member.Call.Record($0, revision: fresh.revision) }.distinct
            } as: { row, _ in
                row
            }
            try Self.store(fresh, on: connection) { fresh in
                fresh.facts.references.map { Census.Reference.Record($0, revision: fresh.revision) }.distinct
            } as: { row, _ in
                row
            }
            try Self.store(fresh, on: connection) { fresh in
                fresh.facts.packages.flatMap { referred[$0.id] ?? [] }.map { Census.Reference.Resolved.Record($0, revision: fresh.revision) }.distinct
            } as: { row, _ in
                row
            }
            try Census.Query.Tracking(tracked, at: run.at).run(connection)
            return .init(run: run.id, stored: Cardinal(UInt(fresh.count)), known: Cardinal(UInt(already)))
        }

        static func store<Fact, Row: SQL::SQL.Table & Sendable>(
            _ fresh: [Fresh],
            on connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable,
            _ facts: (Fresh) -> [Fact],
            as row: (Fact, Census.Revision.ID) -> Row
        ) throws(ISO.`9075`.`3`.Error) where Row.QueryOutput == Row {
            for new in fresh {
                try facts(new).forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                    try Census.Query.Storing(chunk.map { row($0, new.revision) }).run(connection)
                }
            }
        }
    }
#endif
