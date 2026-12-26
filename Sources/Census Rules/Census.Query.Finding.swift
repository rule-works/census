#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_3
    public import SQL
    public import Tagged

    extension Census.Query {
        // The findings of a run, in place of those it held. A finding that another run holds already is not written again.
        public struct Finding: Sendable {
            public let findings: [Census.Finding]
            public let run: Census.Run.ID

            public init(_ findings: [Census.Finding], in run: Census.Run.ID) {
                self.findings = findings
                self.run = run
            }
        }
    }

    extension Census.Query.Finding: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) -> Swift.Void {
            var known: [[Swift.String?]: Swift.Int] = [:]
            for stored in try Census.Finding.Stored.fetch.all(connection, maximum: Census.Bound.run) { known[stored.text] = stored.id }
            var latest = try Census.Finding.Stored.latest.fetch.one(connection).flatMap { $0 } ?? 0
            var fresh: [Census.Finding.Stored] = []
            var found: [Census.Finding.Found] = []
            for finding in findings {
                let stored = Census.Finding.Stored(finding, id: latest + 1)
                if let id = known[stored.text] {
                    found.append(.init(id, in: run))
                    continue
                }
                latest += 1
                known[stored.text] = latest
                fresh.append(stored)
                found.append(.init(latest, in: run))
            }
            try Census.Finding.Found.all.of(run).delete().execute(connection)
            try Census.Query.Inserting(fresh).run(connection)
            try Census.Query.Inserting(found).run(connection)
            try Census.Finding.Stored.unfound.execute(connection)
        }
    }
#endif
