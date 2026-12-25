#if Rules
    public import Cardinal
    public import Census
    public import GitHub_API
    import Census_SQL
    public import ISO_9075_3
    import SQL
    public import Tagged

    extension Census {
        @frozen public struct Rules<Database: ISO.`9075`.`3`.Reader>: Sendable {
            public let database: Database

            public init(_ database: Database) {
                self.database = database
            }
        }
    }

    extension Census.Rules {
        public func findings(
            of rules: [Census.Rule] = Census.Rule.listed,
            in run: Census.Run.ID? = nil
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Finding] {
            try await Self.findings(self, of: rules, in: run)
        }

        public func usage(
            from index: Census.Usage.Index = .init()
        ) async throws(ISO.`9075`.`3`.Error) -> (run: Census.Run.ID, index: Census.Usage.Index)? {
            try await Self.usage(self, from: index)
        }

        public func reading(
            of rules: [Census.Rule] = Census.Rule.allCases,
            in run: Census.Run.ID? = nil,
            hiding hidden: [Swift.String] = []
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Rule.Reading] {
            try await Self.reading(self, of: rules, in: run, hiding: hidden)
        }

        public func judged(
            of rules: [Census.Rule] = Census.Rule.listed,
            in run: Census.Run.ID? = nil
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Judged {
            try await Self.judged(try await findings(of: rules, in: run), in: self)
        }

        public func levels(of repository: Census.Repository.ID) async throws(ISO.`9075`.`3`.Error) -> [Census.Finding.Level] {
            try await Self.levels(self, of: repository)
        }

        public func opened() async throws(ISO.`9075`.`3`.Error) -> Swift.Set<Swift.String> {
            try await Self.opened(self)
        }

        public func traits(in run: Census.Run.ID? = nil) async throws(ISO.`9075`.`3`.Error) -> [Census.Traits.Derived] {
            try await Self.traits(self, in: run)
        }

        public func burdens(in run: Census.Run.ID? = nil) async throws(ISO.`9075`.`3`.Error) -> [Census.Burden] {
            try await Self.burdens(self, in: run)
        }

        public func catalogue(in run: Census.Run.ID? = nil) async throws(ISO.`9075`.`3`.Error) -> Census.Catalogue {
            try await Self.catalogue(self, in: run)
        }

        public func gaps(
            of repository: Census.Repository.ID? = nil,
            hiding hidden: [Swift.String] = [],
            limit: Cardinal = Census.Gaps.listed
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Gaps {
            try await Self.gaps(self, .init(of: repository, hiding: hidden, limit: limit))
        }

        public func entry(of repository: Census.Repository.ID, in run: Census.Run.ID? = nil) async throws(ISO.`9075`.`3`.Error) -> Census.Catalogue.Entry? {
            try await Self.entry(self, of: repository, in: run)
        }

        public func kinds(in run: Census.Run.ID? = nil) async throws(ISO.`9075`.`3`.Error) -> [Census.Kind] {
            try await Self.kinds(self, in: run)
        }

        public func work(
            in run: Census.Run.ID? = nil
        ) async throws(ISO.`9075`.`3`.Error) -> (judged: Census.Judged, heights: [Census.Package.ID: Swift.Int]) {
            try await Self.work(self, in: run)
        }

        public func worklist(
            in run: Census.Run.ID? = nil
        ) async throws(ISO.`9075`.`3`.Error) -> (findings: [Census.Finding], kinds: [Census.Kind], depths: [Census.Package.ID: Swift.Int]) {
            try await Self.worklist(self, in: run)
        }

        public func thinning(in run: Census.Run.ID? = nil) async throws(ISO.`9075`.`3`.Error) -> Census.Thinning {
            try await Self.thinning(self, in: run)
        }

        public func namesakes(in run: Census.Run.ID? = nil) async throws(ISO.`9075`.`3`.Error) -> [Census.Namesake] {
            try await Self.namesakes(self, in: run)
        }

        public func settled(in run: Census.Run.ID? = nil) async throws(ISO.`9075`.`3`.Error) -> [Census.Settled] {
            try await Self.settled(self, in: run)
        }

        public func matches(
            of words: [Swift.String],
            hiding hidden: [Census.Repository.ID] = [],
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every,
            limit: Cardinal = Census.Interface.Matches.bound
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Interface.Matches {
            try await Self.matches(self, of: words, hiding: hidden, showing: visibilities, limit: limit)
        }

        public func verdicts() async throws(ISO.`9075`.`3`.Error) -> [Census.Verdict] {
            try await Self.verdicts(self)
        }

        public func roles(in run: Census.Run.ID? = nil) async throws(ISO.`9075`.`3`.Error) -> [Census.Role] {
            try await Self.roles(self, in: run)
        }

        public func shapes(in run: Census.Run.ID? = nil) async throws(ISO.`9075`.`3`.Error) -> Census.Shape.Rows {
            try await Self.shapes(self, in: run)
        }

        public func locks(in run: Census.Run.ID? = nil) async throws(ISO.`9075`.`3`.Error) -> Census.Lock.Report {
            try await Self.locks(self, in: run)
        }
    }

    extension Census.Rules {
        static func findings(
            _ rules: Self,
            of asked: [Census.Rule],
            in run: Census.Run.ID?
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Finding] {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Finding] in
                guard let run = try Census.Query.Shown(or: run).run(connection) else { return [] }
                if try Census.Query.Derived(run).run(connection) {
                    let stored = try Census.Query.Stored(of: asked.filter { !Census.Rule.usage.contains($0) }, in: run).run(connection)
                    let counted = asked.filter(Census.Rule.usage.contains)
                    guard !counted.isEmpty, try Census.Query.Latest(or: run).run(connection) != nil else { return stored }
                    return stored + (try Census.Query.Findings(of: counted, in: run).run(connection))
                }
                return try Census.Query.Findings(of: asked, in: run).run(connection)
            }
        }

        static func usage(
            _ rules: Self,
            from index: Census.Usage.Index
        ) async throws(ISO.`9075`.`3`.Error) -> (run: Census.Run.ID, index: Census.Usage.Index)? {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> (run: Census.Run.ID, index: Census.Usage.Index)? in
                guard let run = try Census.Query.Latest().run(connection) else { return nil }
                return (run, try Census.Query.Usage(of: run, from: index).run(connection))
            }
        }

        static func reading(
            _ rules: Self,
            of asked: [Census.Rule],
            in run: Census.Run.ID?,
            hiding hidden: [Swift.String]
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Rule.Reading] {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Rule.Reading] in
                guard let held = try Census.Query.Latest(or: run).run(connection) else { return run == nil ? asked.map { .init(rule: $0, read: 0) } : [] }
                return try Census.Query.Reading(of: asked, in: held, hiding: hidden).run(connection)
            }
        }

        static func judged(_ findings: [Census.Finding], in rules: Self) async throws(ISO.`9075`.`3`.Error) -> Census.Judged {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> Census.Judged in
                try Census.Query.Judged(findings).run(connection)
            }
        }

        static func levels(_ rules: Self, of repository: Census.Repository.ID) async throws(ISO.`9075`.`3`.Error) -> [Census.Finding.Level] {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Finding.Level] in
                try Census.Query.Levels(of: repository).run(connection)
            }
        }

        static func opened(_ rules: Self) async throws(ISO.`9075`.`3`.Error) -> Swift.Set<Swift.String> {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> Swift.Set<Swift.String> in
                try Census.Query.Opened().run(connection)
            }
        }

        static func traits(_ rules: Self, in run: Census.Run.ID?) async throws(ISO.`9075`.`3`.Error) -> [Census.Traits.Derived] {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Traits.Derived] in
                guard let run = try Census.Query.Latest(or: run).run(connection) else { return [] }
                return try Census.Query.Traits(of: run).run(connection).derived
            }
        }

        static func burdens(_ rules: Self, in run: Census.Run.ID?) async throws(ISO.`9075`.`3`.Error) -> [Census.Burden] {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Burden] in
                guard let run = try Census.Query.Latest(or: run).run(connection) else { return [] }
                return try Census.Query.Traits(of: run).run(connection).burdens
            }
        }

        static func matches(
            _ rules: Self,
            of words: [Swift.String],
            hiding hidden: [Census.Repository.ID],
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility>,
            limit: Cardinal
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Interface.Matches {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> Census.Interface.Matches in
                try Census.Query.Matches(words: words, hiding: hidden, showing: visibilities, limit: limit).run(connection)
            }
        }

        static func catalogue(_ rules: Self, in run: Census.Run.ID?) async throws(ISO.`9075`.`3`.Error) -> Census.Catalogue {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> Census.Catalogue in
                guard let run = try Census.Query.Shown(or: run).run(connection) else { return Census.Catalogue([]) }
                var catalogue: Census.Catalogue
                var heights: [Census.Package.ID: Swift.Int]
                if try Census.Query.Derived(run).run(connection) {
                    catalogue = try Census.Query.Entries(of: run).run(connection)
                    heights = try Census.Query.Depths(of: run).run(connection)
                } else {
                    let structure = try Census.Query.Structure(of: run).run(connection)
                    catalogue = try Census.Query.Catalogue(of: run, graph: structure).run(connection)
                    heights = try Census.Query.Heights(of: run).run(connection)
                }
                for entry in catalogue.entries { heights[Census.Package.ID(entry.repository.underlying)] = nil }
                catalogue.heights = [Census.Height](heights)
                return catalogue
            }
        }

        static func entry(
            _ rules: Self,
            of repository: Census.Repository.ID,
            in run: Census.Run.ID?
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Catalogue.Entry? {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> Census.Catalogue.Entry? in
                guard let run = try Census.Query.Shown(or: run).run(connection) else { return nil }
                if try Census.Query.Derived(run).run(connection) {
                    return try Census.Query.Entry(of: repository, in: run).run(connection)
                }
                let structure = try Census.Query.Structure(of: run).run(connection)
                return try Census.Query.Catalogue(of: run, graph: structure).run(connection).entry(of: repository)
            }
        }

        static func gaps(_ rules: Self, _ query: Census.Query.Gaps) async throws(ISO.`9075`.`3`.Error) -> Census.Gaps {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> Census.Gaps in
                try query.run(connection)
            }
        }

        static func kinds(_ rules: Self, in run: Census.Run.ID?) async throws(ISO.`9075`.`3`.Error) -> [Census.Kind] {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Kind] in
                guard let run = try Census.Query.Latest(or: run).run(connection) else { return [] }
                return try Census.Query.Kinds(in: run).run(connection)
            }
        }

        static func work(
            _ rules: Self,
            in run: Census.Run.ID?
        ) async throws(ISO.`9075`.`3`.Error) -> (judged: Census.Judged, heights: [Census.Package.ID: Swift.Int]) {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> (judged: Census.Judged, heights: [Census.Package.ID: Swift.Int]) in
                guard let run = try Census.Query.Shown(or: run).run(connection) else { return (Census.Judged(findings: []), [:]) }
                if try Census.Query.Derived(run).run(connection) {
                    let findings = try Census.Query.Stored(of: Census.Rule.listed, in: run).run(connection)
                    return (try Census.Query.Judged(findings).run(connection), try Census.Query.Depths(of: run).run(connection))
                }
                let findings = try Census.Query.Findings(of: Census.Rule.listed, in: run).run(connection)
                return (try Census.Query.Judged(findings).run(connection), try Census.Query.Heights(of: run).run(connection))
            }
        }

        static func worklist(
            _ rules: Self,
            in run: Census.Run.ID?
        ) async throws(ISO.`9075`.`3`.Error) -> (findings: [Census.Finding], kinds: [Census.Kind], depths: [Census.Package.ID: Swift.Int]) {
            try await rules.database.read {
                connection throws(ISO.`9075`.`3`.Error) -> (findings: [Census.Finding], kinds: [Census.Kind], depths: [Census.Package.ID: Swift.Int]) in
                guard let shown = try Census.Query.Shown(or: run).run(connection) else { return ([], [], [:]) }
                let derived = try Census.Query.Derived(shown).run(connection)
                let stored = derived ? try Census.Query.Stored(of: Census.Rule.listed, in: shown).run(connection) : []
                guard let held = try Census.Query.Latest(or: run).run(connection) else {
                    return (stored, [], try Census.Query.Depths(of: shown).run(connection))
                }
                let graph = try Census.Query.Graph(of: held).run(connection)
                if derived { return (stored, graph.kinds, graph.depths) }
                let findings = try Census.Query.Findings(of: Census.Rule.listed, in: held, graph: graph).run(connection)
                return (findings, graph.kinds, graph.depths)
            }
        }

        static func thinning(_ rules: Self, in run: Census.Run.ID?) async throws(ISO.`9075`.`3`.Error) -> Census.Thinning {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> Census.Thinning in
                guard let run = try Census.Query.Latest(or: run).run(connection) else {
                    return Census.Thinning(repositories: [], imports: [])
                }
                return try Census.Query.Thinning(of: run).run(connection)
            }
        }

        static func namesakes(_ rules: Self, in run: Census.Run.ID?) async throws(ISO.`9075`.`3`.Error) -> [Census.Namesake] {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Namesake] in
                guard let run = try Census.Query.Shown(or: run).run(connection) else { return [] }
                return try Census.Query.Namesakes(of: run).run(connection)
            }
        }

        static func settled(_ rules: Self, in run: Census.Run.ID?) async throws(ISO.`9075`.`3`.Error) -> [Census.Settled] {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Settled] in
                guard let run = try Census.Query.Latest(or: run).run(connection) else { return [] }
                return try Census.Query.Settled(of: run).run(connection)
            }
        }

        static func verdicts(_ rules: Self) async throws(ISO.`9075`.`3`.Error) -> [Census.Verdict] {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Verdict] in
                try Census.Query.Verdicts().run(connection)
            }
        }

        static func roles(_ rules: Self, in run: Census.Run.ID?) async throws(ISO.`9075`.`3`.Error) -> [Census.Role] {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Role] in
                guard let run = try Census.Query.Latest(or: run).run(connection) else { return [] }
                return try Census.Query.Roles(of: run).run(connection)
            }
        }

        static func shapes(_ rules: Self, in run: Census.Run.ID?) async throws(ISO.`9075`.`3`.Error) -> Census.Shape.Rows {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> Census.Shape.Rows in
                guard let run = try Census.Query.Latest(or: run).run(connection) else { return Census.Shape.Rows(rows: [], unread: []) }
                return try Census.Query.Shapes(of: run).run(connection)
            }
        }

        static func locks(_ rules: Self, in run: Census.Run.ID?) async throws(ISO.`9075`.`3`.Error) -> Census.Lock.Report {
            try await rules.database.read { connection throws(ISO.`9075`.`3`.Error) -> Census.Lock.Report in
                guard let run = try Census.Query.Latest(or: run).run(connection) else { return Census.Lock.Report(locks: [], unread: []) }
                return try Census.Query.Locks(of: run).run(connection)
            }
        }
    }
#endif
