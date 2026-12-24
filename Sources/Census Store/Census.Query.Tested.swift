#if Store
    import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Tagged

    extension Census.Query {
        public struct Tested: Sendable {
            public let repository: Census.Repository.ID
            public let hidden: [Census.Repository.ID]

            public init(repository: Census.Repository.ID, hiding hidden: [Census.Repository.ID] = []) {
                self.repository = repository
                self.hidden = hidden
            }
        }
    }

    extension Census.Query.Tested: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Testing.Report? {
            let key = repository.underlying.lowercased()
            let rows = try Census.Testing.Count.Record.of(key).newest()
                .limit(Swift.Int(clamping: Census.Testing.Report.bound) * Census.Testing.Rule.allCases.count)
                .fetch.all(connection)
            guard !rows.isEmpty else { return nil }
            var heads: [Census.Testing.Head] = []
            for row in rows {
                guard let head = Git.Object.ID(rawValue: row.head), let rule = Census.Testing.Rule(rawValue: row.rule) else { continue }
                let count = Census.Testing.Count(rule: rule, findings: Cardinal(Swift.UInt(Swift.max(0, row.findings))))
                let earlier = heads.last?.head == head ? heads.removeLast().counts : []
                heads.append(.init(head: head, platform: row.platform, run: row.run, at: row.at, counts: earlier + [count]))
            }
            let below = try Self.below(repository, on: connection)
            let read = Swift.Set(try Census.Testing.Count.Record.held(below.keys.sorted()).fetch.all(connection, maximum: Census.Bound.source))
            var copies: [(test: Census.Testing.Place, below: [Census.Testing.Place])] = []
            for row in try Census.Testing.Body.Record.shared(by: key, with: read.sorted()).fetch.all(connection, maximum: Census.Bound.source) {
                let (name, file, line, other, called, place, at) = row
                guard let test = Census.Testing.Place(stored: name, in: repository, file: file, line: line),
                    let twin = Census.Testing.Place(stored: called, in: below[other] ?? .init(other), file: place, line: at)
                else { continue }
                if copies.last?.test == test {
                    copies[copies.count - 1].below.append(twin)
                } else {
                    copies.append((test, [twin]))
                }
            }
            let concealed = Swift.Set(hidden.map { $0.underlying.lowercased() })
            return Census.Testing.Report(
                repository: repository,
                heads: heads,
                copies: copies.compactMap { copy in
                    let shown = copy.below.filter { !concealed.contains($0.repository.underlying.lowercased()) }
                    return shown.isEmpty ? nil : .init(test: copy.test, below: shown)
                },
                unread: below.keys.sorted().filter { !read.contains($0) && !concealed.contains($0) }.compactMap { below[$0] }
            )
        }

        static func below(
            _ repository: Census.Repository.ID,
            on connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable
        ) throws(ISO.`9075`.Error) -> [Swift.String: Census.Repository.ID] {
            let asked = repository.underlying.lowercased()
            guard let run = try Census.Query.Latest().run(connection) else { return [:] }
            var names: [Swift.Int: Swift.String] = [:]
            for (revision, name) in try Census.Run.Member.owned(in: run).fetch.all(connection, maximum: Census.Bound.source) { names[revision] = name }
            var takes: [Swift.Int: [Swift.Int]] = [:]
            for (source, target) in try Census.Mention.Record.dependencies(in: run).fetch.all(connection, maximum: Census.Bound.source) {
                takes[source, default: []].append(target)
            }
            var pending = names.filter { $0.value.lowercased() == asked }.map(\.key)
            var seen = Swift.Set(pending)
            while let next = pending.popLast() {
                for taken in takes[next] ?? [] where seen.insert(taken).inserted { pending.append(taken) }
            }
            var found: [Swift.String: Census.Repository.ID] = [:]
            for revision in seen {
                guard let name = names[revision], name.lowercased() != asked else { continue }
                found[name.lowercased()] = .init(name)
            }
            return found
        }
    }
#endif
