#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_3
    public import SQL
    import Tagged

    extension Census.Query {
        public struct Piecing: Sendable {
            public let reading: Census.Run.Reading
            public let piece: Swift.Int

            public init(_ reading: Census.Run.Reading, piece: Swift.Int) {
                self.reading = reading
                self.piece = piece
            }
        }
    }

    extension Census.Query.Piecing: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Swift.Bool {
            try Census.Query.Proceeding().run(connection)
            guard let facts = reading.revisions.first else { return false }
            let repository = facts.revision.repository.id.underlying
            let head = facts.revision.commit.description
            let version = Census.Revision.Facts.version.underlying
            if try Census.Revision.Record.stored(repository, at: head, reader: version).fetch.one(connection) != nil { return true }
            let pending = try Census.Revision.Record.pending(repository, at: head, reader: version).fetch.one(connection)
            let id: Swift.Int
            if piece == 1 {
                if let stale = pending?.0 {
                    try Census.Member.Use.Record.removal(of: [stale]).execute(connection)
                    try Census.Member.Call.Record.removal(of: [stale]).execute(connection)
                    try Census.Reference.Record.removal(of: [stale]).execute(connection)
                    try Census.Reference.Resolved.Record.removal(of: [stale]).execute(connection)
                    try Census.Mention.Record.removal(of: [stale]).execute(connection)
                    try Census.Mention.File.all.of([stale]).delete().execute(connection)
                    try Census.Revision.Record.removal(of: [stale]).execute(connection)
                }
                id = (try Census.Revision.Record.latest.fetch.one(connection).flatMap { $0 } ?? 0) + 1
                let waiting = Census.Revision.Facts(
                    revision: .init(repository: facts.revision.repository, commit: facts.revision.commit, dirty: true),
                    description: "\(piece)"
                )
                try Census.Query.Storing([Census.Revision.Record(waiting, id: .init(id))]).run(connection)
            } else {
                guard let pending, let held = pending.1.flatMap({ Swift.Int($0) }), held >= piece - 1 else { return false }
                if held >= piece { return true }
                id = pending.0
                try Census.Revision.Record.counting(id, pieces: piece).execute(connection)
            }
            let revision = Census.Revision.ID(id)
            let fresh = [Census.Query.Writing.Fresh(facts: facts, revision: revision, stands: false, waits: true)]
            try Census.Query.Writing.store(fresh, on: connection) {
                [Census.Member.Use](counted: $0.facts.uses)
            } as: {
                Census.Member.Use.Record($0, revision: $1)
            }
            try Census.Query.Writing.store(fresh, on: connection) { fresh in
                fresh.facts.calls.map { Census.Member.Call.Record($0, revision: fresh.revision) }.distinct
            } as: { row, _ in
                row
            }
            try Census.Query.Writing.store(fresh, on: connection) { fresh in
                fresh.facts.references.map { Census.Reference.Record($0, revision: fresh.revision) }.distinct
            } as: { row, _ in
                row
            }
            try Census.Query.Writing.store(fresh, on: connection) { fresh in
                reading.resolved.map { Census.Reference.Resolved.Record($0, revision: fresh.revision) }.distinct
            } as: { row, _ in
                row
            }
            try Census.Query.Mentioning(facts.mentions, in: revision).run(connection)
            return true
        }
    }
#endif
