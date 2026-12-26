#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_3
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Mentioning: Sendable {
            public let mentions: [Census.Mention]
            public let revision: Census.Revision.ID

            public init(_ mentions: [Census.Mention], in revision: Census.Revision.ID) {
                self.mentions = mentions
                self.revision = revision
            }
        }
    }

    extension Census.Query.Mentioning: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) {
            guard !mentions.isEmpty else { return }
            var known: [[Swift.String]: Swift.Int] = [:]
            for file in try Census.Mention.File.all.of([revision.underlying]).fetch.all(connection, maximum: Census.Bound.source) {
                known[[file.package, file.target, file.file]] = file.id
            }
            var latest = try Census.Mention.File.latest.fetch.one(connection).flatMap { $0 } ?? 0
            var fresh: [Census.Mention.File] = []
            var records: [Census.Mention.Record] = []
            for mention in mentions {
                let file = Census.Mention.File(of: mention, revision: revision, id: latest + 1)
                let key = [file.package, file.target, file.file]
                if let id = known[key] {
                    records.append(.init(mention, file: id))
                    continue
                }
                latest += 1
                known[key] = latest
                fresh.append(file)
                records.append(.init(mention, file: latest))
            }
            try Census.Query.Storing(fresh).run(connection)
            try Census.Query.Storing(records).run(connection)
        }
    }
#endif
