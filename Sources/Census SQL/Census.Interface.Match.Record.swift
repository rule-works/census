#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Interface.Match {
        @Selection
        public struct Record: Equatable, Sendable {
            public let repository: String
            public let module: String
            public let kind: String
            public let name: String
            public let declaration: String
            public let `class`: String?
            public let depth: Int?
        }
    }

    extension Census.Interface.Match {
        public init(_ record: Record) {
            self.init(
                repository: Census.Repository.ID(record.repository),
                module: record.module,
                kind: record.kind,
                name: record.name,
                declaration: record.declaration,
                class: record.class.flatMap(Census.Repository.Class.init(rawValue:)),
                depth: record.depth.flatMap { UInt(exactly: $0) }.map(Cardinal.init)
            )
        }
    }

    extension Census.Interface.Symbol.Record.TableColumns {
        public func holds(_ word: Swift.String) -> some SQL::SQL.Query.Expression<Swift.Bool> {
            let lowered = word.lowercased()
            let named: some SQL::SQL.Query.Expression<Swift.Bool> = name.lower().contains(literal: lowered)
            let signed: some SQL::SQL.Query.Expression<Swift.Bool> = declaration.lower().contains(literal: lowered)
            return named || signed
        }
    }

    extension SQL::SQL.Where where From == Census.Interface.Symbol.Record {
        public func holding(_ words: [Swift.String]) -> Self {
            var found = self
            for word in words { found = found.where { $0.holds(word) } }
            return found
        }

        public func shown(hiding hidden: [Swift.String]) -> Self {
            guard !hidden.isEmpty else { return self }
            return self.where { !$0.repository.in(hidden) }
        }
    }

    extension Census.Interface.Match.Record {
        static let unplaced = Swift.Int(Swift.Int32.max)

        public static func matching(
            _ symbols: SQL::SQL.Where<Census.Interface.Symbol.Record>,
            in run: Census.Run.ID,
            limit: Cardinal
        ) -> some SQL::SQL.Statement<Self> {
            let placed = symbols.join(left: Census.Catalogue.Record.all) { s, c in
                c.run.eq(run.underlying) && c.repository.lower().eq(s.repository)
            }
            return
                placed
                .order { s, c in (c.depth ?? Self.unplaced, s.repository, s.ordinal) }
                .limit { _, _ in Swift.Int(clamping: limit) }
                .select { s, c in
                    let repository: some SQL::SQL.Query.Expression<Swift.String> = c.repository ?? s.repository
                    return Columns(
                        repository: repository,
                        module: s.module,
                        kind: s.kind,
                        name: s.name,
                        declaration: s.declaration,
                        class: c.class,
                        depth: c.depth
                    )
                }
        }
    }
#endif
