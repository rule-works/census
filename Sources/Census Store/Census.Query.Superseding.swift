#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Standard_Library_Extensions
    public import Tagged

    extension Census.Query {
        public struct Superseding: Sendable {
            public let run: Census.Run.ID

            public init(by run: Census.Run.ID) {
                self.run = run
            }
        }
    }

    extension Census.Query.Superseding: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) {
            try Census.Query.Proceeding().run(connection)
            try Census.Run.Member.removal(before: run).execute(connection)
            try Census.Run.Record.removal(underivedBefore: run).execute(connection)
            try Census.Query.Proceeding().run(connection)
            let orphans = try Census.Revision.Record.orphans.fetch.all(connection, maximum: Census.Bound.run)
            try orphans.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.Error) in
                let listed = Swift.Array(chunk)
                try Census.Query.Proceeding().run(connection)
                try Census.Package.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Dependency.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Trait.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Product.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Target.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Requirement.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Declaration.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Import.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Lock.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Body.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Parts.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Copy.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Passage.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Mention.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Failure.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Declaration.Written.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Member.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Extension.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Member.Use.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Member.Call.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Reference.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Reference.Resolved.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Revision.Record.removal(of: listed).execute(connection)
            }
        }
    }
#endif
