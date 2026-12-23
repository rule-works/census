#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    import Product_Macro
    public import SQL
    public import Tagged

    extension Census.Query {
        @Memberwise
        public struct Deriving: Sendable {
            public let run: Census.Run.ID
        }
    }

    extension Census.Query.Deriving: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Swift.Void {
            try Census.Query.Classing(run: run).run(connection)
            let graph = try Census.Query.Graph(of: run).run(connection)
            let catalogue = try Census.Query.Catalogue(of: run, graph: graph).run(connection)
            let findings = try Census.Query.Findings(of: Census.Rule.listed, in: run, graph: graph).run(connection)
            try Census.Catalogue.Record.removal(of: run).execute(connection)
            try Census.Finding.Stored.removal(of: run).execute(connection)
            try Census.Run.Derived.removal(of: run).execute(connection)
            var seen: Swift.Set<Swift.String> = []
            let unique = catalogue.entries.filter { seen.insert($0.repository.underlying).inserted }
            try Census.Query.Inserting(unique.map { Census.Catalogue.Record($0, run: run) }).run(connection)
            try Census.Query.Inserting(findings.map { Census.Finding.Stored($0, run: run) }).run(connection)
            try Census.Height.Record.removal(of: run).execute(connection)
            let heights = try Census.Query.Heights(of: run).run(connection)
            try Census.Query.Inserting([Census.Height](heights).map { Census.Height.Record($0, run: run) }).run(connection)
            try Census.Query.Levelling(of: run, findings: findings).run(connection)
            try Census.Namesake.Stored.removal(of: run).execute(connection)
            let namesakes = try Census.Namesake.statement(of: run).fetch.all(connection, maximum: Census.Bound.run)
            try Census.Query.Inserting(namesakes.map { Census.Namesake.Stored($0, run: run) }).run(connection)
            try Census.Run.Derived.insertion([Census.Run.Derived(run: run)]).execute(connection)
        }
    }
#endif
