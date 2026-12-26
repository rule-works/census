#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_3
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
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) {
            try Census.Query.Proceeding().run(connection)
            try Census.Run.Member.removal(before: run).execute(connection)
            try Census.Run.Record.removal(underivedBefore: run).execute(connection)
            try Census.Finding.Stored.unfound.execute(connection)
            try Census.Query.Proceeding().run(connection)
            let orphans = try Census.Revision.Record.orphans.fetch.all(connection, maximum: Census.Bound.run)
            try orphans.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                let listed = Swift.Array(chunk)
                try Census.Query.Proceeding().run(connection)
                try Census.Query.Stripping(listed).run(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Package.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Dependency.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Target.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Declaration.Record.removal(of: listed).execute(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Revision.Record.removal(of: listed).execute(connection)
            }
            try Census.Query.Proceeding().run(connection)
            let apart = try Census.Revision.Record.apart.fetch.all(connection, maximum: Census.Bound.run)
            try apart.forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.`3`.Error) in
                let listed = Swift.Array(chunk)
                try Census.Query.Stripping(listed).run(connection)
                try Census.Query.Proceeding().run(connection)
                try Census.Revision.Record.stripping(listed).execute(connection)
            }
        }
    }
#endif
