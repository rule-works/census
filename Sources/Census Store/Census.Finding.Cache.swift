#if Store
    public import Census
    import Census_Rules
    import GitHub_API
    public import ISO_9075_3
    import Tagged

    extension Census.Finding {
        public actor Cache<Database: ISO.`9075`.`3`.Database> {
            private let database: Database
            private var usage: (run: Census.Run.ID, index: Census.Usage.Index)?
            private var held: (run: Census.Run.ID, rules: [Census.Rule], findings: [Census.Finding])?

            public init(_ database: Database) {
                self.database = database
            }

            public func read(_ rules: [Census.Rule]) async -> [Census.Finding]? {
                guard let run = try? await Census.Store(database).newest()?.id else { return nil }
                if let held, held.run == run, held.rules == rules { return held.findings }
                let counted = rules.filter(Census.Rule.usage.contains)
                let others = rules.filter { !Census.Rule.usage.contains($0) }
                var found: [Census.Finding] = []
                if !others.isEmpty {
                    guard let read = try? await Census.Rules(database).findings(of: others, in: run) else { return nil }
                    found = read
                }
                if !counted.isEmpty {
                    if usage?.run != run {
                        guard let read = try? await Census.Rules(database).usage(from: usage?.index ?? .init()) else { return nil }
                        usage = read
                    }
                    guard let usage else { return nil }
                    found += usage.index.findings(of: counted)
                }
                guard let placements = try? await Census.Store(database).placements() else { return nil }
                let open = Swift.Set(placements.filter { $0.visibility == .public && !$0.archived }.map { $0.repository.description.lowercased() })
                let findings = found.filter { open.contains($0.repository.underlying.lowercased()) }
                held = (run, rules, findings)
                return findings
            }
        }
    }
#endif
