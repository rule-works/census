#if Store
    public import Cardinal
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_3
    public import SQL
    import Tagged

    extension Census.Query {
        public struct Mentions: Sendable {
            public let module: Swift.String
            public let name: Swift.String
            public let hidden: [Swift.String]
            public let limit: Cardinal
            public let after: Cardinal

            public init(
                module: Swift.String,
                name: Swift.String,
                hiding hidden: [Census.Repository.ID] = [],
                limit: Cardinal = Census.Mention.Report.bound,
                after: Cardinal = 0
            ) {
                self.module = module
                self.name = name
                self.hidden = hidden.map { $0.underlying.lowercased() }
                self.limit = Swift.min(limit, Census.Mention.Report.most)
                self.after = after
            }
        }
    }

    extension Census.Query.Mentions: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Census.Mention.Report {
            let nothing = Census.Mention.Report(module: module, name: name, declaring: [], uses: [], left: 0, unread: [])
            guard let run = try Census.Query.Latest().run(connection) else { return nothing }
            let targets = [module, module.replacing("_", with: " "), module.replacing("_", with: "-")]
            let declaring = try Census.Mention.Record.declaring(targets, in: run).fetch.all(connection, maximum: Census.Bound.source)
            guard !declaring.isEmpty else { return nothing }
            var dependents: [Swift.Int: [Swift.Int]] = [:]
            for (source, target) in try Census.Mention.Record.dependencies(in: run).fetch.all(connection, maximum: Census.Bound.source) {
                dependents[target, default: []].append(source)
            }
            var seen = Swift.Set(declaring.map(\.0))
            var pending = Swift.Array(seen)
            while let next = pending.popLast() {
                for dependent in dependents[next] ?? [] where seen.insert(dependent).inserted { pending.append(dependent) }
            }
            let asked = Census.Mention.Record.writing(name, in: seen.sorted(), hiding: hidden)
            let total = Cardinal(Swift.UInt(clamping: try Census.Mention.Record.total(of: asked).fetch.one(connection) ?? 0))
            let uses = try Census.Mention.Record.uses(of: asked, limit: limit, after: after)
                .fetch.all(connection, maximum: Census.Bound.source)
                .compactMap { repository, package, target, file, lines -> Census.Mention.Use? in
                    guard let file = Git.Path(rawValue: file) else { return nil }
                    return Census.Mention.Use(
                        repository: .init(repository),
                        package: package,
                        target: target,
                        file: file,
                        lines: lines.split(separator: ",").compactMap { Swift.UInt($0) }.map { Cardinal($0) }
                    )
                }
            let shown = Swift.Int(clamping: after) + uses.count
            func listed(_ repositories: [Swift.String]) -> [Census.Repository.ID] {
                Swift.Set(repositories).filter { !hidden.contains($0.lowercased()) }.sorted().map { Census.Repository.ID($0) }
            }
            return Census.Mention.Report(
                module: module,
                name: name,
                declaring: listed(declaring.map(\.1)),
                uses: uses,
                left: Cardinal(Swift.UInt(Swift.max(0, Swift.Int(clamping: total) - shown))),
                unread: listed(try Census.Mention.Record.unread(in: run).fetch.all(connection, maximum: Census.Bound.source))
            )
        }
    }
#endif
