#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_3
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Findings: Sendable {
            public let rules: [Census.Rule]
            public let run: Census.Run.ID
            public let graph: Census.Graph?

            public init(of rules: [Census.Rule], in run: Census.Run.ID, graph: Census.Graph? = nil) {
                self.rules = rules
                self.run = run
                self.graph = graph
            }
        }
    }

    extension Census.Query.Findings: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> [Census.Finding] {
            var findings: [Census.Finding] = []
            var graph: Census.Graph? = self.graph
            var traits: Census.Traits?
            var usage: Census.Usage.Index?
            var succeeded: [Census.Finding]?
            let passages =
                if rules.contains(where: Census.Rule.passages.contains) {
                    try Census.Passage.Placed.repeated(in: run).fetch.all(connection, maximum: Census.Bound.run).compactMap(Census.Passage.Place.init)
                } else {
                    [Census.Passage.Place]()
                }
            let isCopying = !passages.isEmpty || rules.contains(.bodyCopy)
            let copied =
                if isCopying {
                    try Census.Copy.Placed.repeated(in: run).fetch.all(connection, maximum: Census.Bound.run).map(Census.Copy.Place.init)
                } else {
                    [Census.Copy.Place]()
                }
            let lower = if isCopying { try Census.Query.Taken(of: run).lower(connection) } else { Census.Passage.Lower.none }
            let remedies =
                if isCopying {
                    try Census.Query.Remedying(of: run, copies: copied, passages: passages, over: lower)
                        .run(connection)
                } else {
                    Census.Finding.Remedies.none
                }
            for rule in rules {
                if rule == .bodyCopy {
                    let documents = Swift.Set(copied.flatMap { [Census.RFC](named: .init($0.repository.underlying)) })
                    let succession = try Census.Query.Successors(of: documents).run(connection)
                    findings += Census.Rule.ordered(.init(copying: copied, remedies: remedies, succession: succession))
                } else if Census.Rule.passages.contains(rule) {
                    findings += Census.Rule.ordered(.init(rule, of: passages, over: lower, remedies: remedies))
                } else if Census.Rule.usage.contains(rule) {
                    let read = if let usage { usage } else { try Census.Query.Usage(of: run).run(connection) }
                    usage = read
                    findings += read.findings(of: [rule])
                } else if Census.Rule.documents.contains(rule) {
                    let read = if let succeeded { succeeded } else { try Census.Query.Succession(run: run).run(connection) }
                    succeeded = read
                    findings += Census.Rule.ordered(read.filter { $0.rule == rule })
                } else if let statement = Census.Rule.statement(for: rule, in: run) {
                    findings += Census.Rule.ordered(try statement.fetch.all(connection, maximum: Census.Bound.run).compactMap(Census.Finding.init))
                } else if [.unnamedTrait, .unneededTrait, .untraitedPartialDependency, .unconditionedTraitDependency].contains(rule) {
                    let read = if let traits { traits } else { try Census.Query.Traits(of: run).run(connection) }
                    traits = read
                    findings += Census.Rule.ordered(read.findings(of: rule))
                } else {
                    let read = if let graph { graph } else { try Census.Query.Graph(of: run).run(connection) }
                    graph = read
                    if rule == .lowerNamespace {
                        let nestings = try Census.Graph.nestings(of: run).fetch.all(connection, maximum: Census.Bound.run).map(Census.Nesting.init)
                        findings += Census.Rule.ordered(.init(lowering: nestings, in: read))
                    } else {
                        findings += Census.Rule.ordered(read.findings(of: rule))
                    }
                }
            }
            return findings
        }
    }
#endif
