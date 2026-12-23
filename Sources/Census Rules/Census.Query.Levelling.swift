#if Rules
    import Cardinal
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Levelling: Sendable {
            public let run: Census.Run.ID
            public let findings: [Census.Finding]

            public init(of run: Census.Run.ID, findings: [Census.Finding]) {
                self.run = run
                self.findings = findings
            }
        }
    }

    extension Census.Query.Levelling: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) {
            let judged = try Census.Query.Judged(findings.filter { Census.Rule.measures.contains($0.rule) }).run(connection)
            var counts: [Swift.String: [Census.Rule: (findings: Cardinal, exceptions: Cardinal)]] = [:]
            for finding in judged.findings {
                counts[finding.repository.underlying.lowercased(), default: [:]][finding.rule, default: (0, 0)].findings += 1
            }
            for finding in judged.exceptions {
                counts[finding.repository.underlying.lowercased(), default: [:]][finding.rule, default: (0, 0)].exceptions += 1
            }
            var levels: [Census.Finding.Level.Record] = []
            var zeros: [Census.Rule.Zero] = []
            let repositories = try Census.Revision.Record.classes(in: run).fetch.all(connection, maximum: Census.Bound.run)
            for (repository, stated, reader) in repositories {
                for (rule, count) in counts[repository] ?? [:] {
                    levels.append(.init(run: run, repository: repository, rule: rule, findings: count.findings, exceptions: count.exceptions))
                }
                guard reader == Census.Revision.Facts.version.underlying else { continue }
                for rule in Census.Rule.ratchets where Census.Rule.judges(rule, stated.flatMap(Census.Repository.Class.init(rawValue:))) {
                    if counts[repository]?[rule]?.findings ?? 0 == 0 { zeros.append(.init(repository: repository, rule: rule)) }
                }
            }
            let held = try Census.Rule.Zero.fetch.all(connection, maximum: Census.Bound.run)
            let known = Swift.Set(held)
            try Census.Finding.Level.Record.removal(of: run).execute(connection)
            try Census.Query.Inserting(levels).run(connection)
            try Census.Query.Inserting(zeros.filter { !known.contains($0) }).run(connection)
        }
    }
#endif
