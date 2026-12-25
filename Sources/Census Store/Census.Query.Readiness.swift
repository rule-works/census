#if Store
    import Cardinal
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
            var texts: [Swift.String: Swift.String] = [:]
            var names: [Swift.String: Swift.String] = [:]
            for (repository, head) in try Census.Query.Heads().run(connection) {
                if let id = Git.Object.ID(rawValue: head) {
                    heads[repository.underlying.lowercased()] = id
                    texts[repository.underlying.lowercased()] = head
                    names[repository.underlying.lowercased()] = repository.underlying
                }
            }
            let asked = repositories.compactMap { texts[$0.underlying.lowercased()] }
            var checks: [Swift.String: [Census.Check]] = [:]
            var lint: [Swift.String: [Census.Lint]] = [:]
            try asked.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                let named = Swift.Array(chunk)
                for check in try Census.Check.Record.of(heads: named).fetch.all(connection, maximum: Census.Bound.fleet).compactMap({ row in try? row.value() }) {
                    checks[check.repository.underlying.lowercased(), default: []].append(check)
                }
                for count in try Census.Lint.Record.of(heads: named).fetch.all(connection, maximum: Census.Bound.fleet).compactMap(Census.read) {
                    lint[count.repository.underlying.lowercased(), default: []].append(count)
                }
            }
            var earlier: [Swift.String: [Census.Check]] = [:]
            try repositories.compactMap { names[$0.underlying.lowercased()] }.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                for check in try Census.Check.Record.verdicts(of: Swift.Array(chunk)).fetch.all(connection, maximum: Census.Bound.fleet).compactMap({ row in try? row.value() }) {
                    earlier[check.repository.underlying.lowercased(), default: []].append(check)
                }
            }
            var zeroed: Swift.Set<Swift.String> = []
            try repositories.map { $0.underlying.lowercased() }.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                zeroed.formUnion(try Census.Lint.Record.zeroed(in: Swift.Array(chunk)).fetch.all(connection, maximum: Census.Bound.fleet))
            }
            let risen = Swift.Dictionary(grouping: try Census.Query.Risen(in: repositories).run(connection)) { $0.repository.underlying.lowercased() }
            let exceptions = try Census.Query.Exceptions().run(connection)
            var cycles: [Census.Finding] = []
            if let run = try Census.Query.Shown(or: nil).run(connection) {
                if try Census.Query.Derived(run).run(connection) {
                    cycles = try Census.Query.Stored(of: [.packageCycle], in: run).run(connection)
                } else {
                    cycles = try Census.Query.Findings(of: [.packageCycle], in: run).run(connection)
                }
            }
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
                    checks: checks[key] ?? [],
                    lint: lint[key] ?? [],
                    exceptions: exceptions.filter { $0.repository.underlying.lowercased() == key },
                    earlier: earlier[key] ?? [],
                    zeroed: zeroed.contains(key),
                    risen: risen[key] ?? [],
                    cycles: cycles
                )
                readiness.tag = tags[key]
                return readiness
            }
        }
    }
#endif
