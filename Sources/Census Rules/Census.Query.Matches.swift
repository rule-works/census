#if Rules
    public import Cardinal
    public import Census
    public import GitHub_API
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Tagged

    extension Census.Query {
        public struct Matches: Sendable {
            public let words: [Swift.String]
            public let hidden: [Swift.String]
            public let visibilities: Swift.Set<GitHub.API.Repository.Visibility>
            public let limit: Cardinal

            public init(
                words: [Swift.String],
                hiding hidden: [Census.Repository.ID] = [],
                showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every,
                limit: Cardinal = Census.Interface.Matches.bound
            ) {
                self.words = words
                self.visibilities = visibilities
                self.hidden = hidden.map { $0.underlying.lowercased() }
                self.limit = limit
            }
        }
    }

    extension Census.Query.Matches: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Interface.Matches {
            guard !words.isEmpty else { return Census.Interface.Matches(words: [], matches: [], left: 0) }
            let visibilities = visibilities
            let symbols = Census.Interface.Symbol.Record.all.holding(words).shown(hiding: hidden)
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
            let total = try symbols.fetch.count(connection)
            let run = try Census.Query.Latest().run(connection) ?? Census.Run.ID(0)
            let matches = try Census.Interface.Match.Record.matching(symbols, in: run, limit: limit)
                .fetch.all(connection, maximum: Census.Bound.run)
                .map(Census.Interface.Match.init)
            let left = Swift.UInt(Swift.max(0, Swift.Int(clamping: total) - matches.count))
            return Census.Interface.Matches(words: words, matches: matches, left: Cardinal(left))
        }
    }
#endif
