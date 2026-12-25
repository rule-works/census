#if Store
    public import Census
    public import ISO_9075_3
    public import SQL
    import Standard_Library_Extensions
    public import Tagged
    public import Census_Rules
    import Census_SQL
    import Git

    extension Census.Query {
        public struct Readiness: Sendable {
            public let repositories: [Census.Repository.ID]

            public init(of repositories: [Census.Repository.ID]) {
                self.repositories = repositories
            }
        }
    }

    extension Census.Query.Readiness: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> [Census.Readiness] {
            var heads: [Swift.String: Git.Object.ID] = [:]
            for (repository, head) in try Census.Query.Heads().run(connection) {
                heads[repository.underlying.lowercased()] = Git.Object.ID(rawValue: head)
            }
            let asked = repositories.map { $0.underlying.lowercased() }
            let standings = try Census.Query.Stood(of: asked).run(connection)
            let unfetched = Swift.Set(standings.values.flatMap(\.beneath).map { $0.underlying.lowercased() }).subtracting(standings.keys)
            let beneath = try Census.Query.Stood(of: unfetched.sorted()).run(connection)
            var below: [Census.Repository.ID: Census.Standing.State] = [:]
            for standing in [standings, beneath].flatMap(\.values) { below[standing.repository] = standing.state }
            let exceptions = try Census.Query.Exceptions().run(connection)
            var unpackaged: Swift.Set<Swift.String> = []
            if let run = try Census.Query.Latest().run(connection) {
                unpackaged = Swift.Set(try Census.Revision.Record.unpackaged(in: run).fetch.all(connection, maximum: Census.Bound.fleet))
            }
            var tags: [Swift.String: Census.Interface.Tag] = [:]
            try repositories.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                for held in try Census.Interface.Tag.Record.all.of(Swift.Array(chunk)).compared().fetch.all(connection, maximum: Census.Bound.fleet) {
                    tags[held.repository] = Git.Object.ID(rawValue: held.head).map { .init(name: held.tag, head: $0) }
                }
            }
            return repositories.map { repository in
                let key = repository.underlying.lowercased()
                if unpackaged.contains(key) { return Census.Readiness(repository: repository, head: heads[key]) }
                var readiness = Census.Readiness(
                    repository: repository,
                    head: heads[key],
                    standing: standings[key],
                    below: below,
                    exceptions: exceptions
                )
                readiness.tag = tags[key]
                return readiness
            }
        }
    }
#endif
