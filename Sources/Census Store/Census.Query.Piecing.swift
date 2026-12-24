#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_Call_Level_Interface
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
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Swift.Bool {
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
            try Census.Query.Storing([Census.Member.Use](counted: facts.uses).map { Census.Member.Use.Record($0, revision: revision) }).run(connection)
            try Census.Query.Storing([Census.Member.Call](counted: facts.calls).map { Census.Member.Call.Record($0, revision: revision) }).run(connection)
            try Census.Query.Storing([Census.Reference](counted: facts.references).map { Census.Reference.Record($0, revision: revision) }).run(connection)
            try Census.Query.Storing([Census.Reference.Resolved](counted: reading.resolved).map { Census.Reference.Resolved.Record($0, revision: revision) }).run(connection)
            try Census.Query.Storing(facts.mentions.map { Census.Mention.Record($0, revision: revision) }).run(connection)
            return true
        }
    }
#endif
