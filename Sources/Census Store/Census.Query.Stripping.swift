#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    public import ISO_9075_3
    public import SQL

    extension Census.Query {
        public struct Stripping: Sendable {
            public let revisions: [Swift.Int]

            public init(_ revisions: [Swift.Int]) {
                self.revisions = revisions
            }
        }
    }

    extension Census.Query.Stripping: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.`3`.Error) {
            let listed = revisions
            try Census.Query.Proceeding().run(connection)
            try Census.Trait.Record.removal(of: listed).execute(connection)
            try Census.Query.Proceeding().run(connection)
            try Census.Product.Record.removal(of: listed).execute(connection)
            try Census.Query.Proceeding().run(connection)
            try Census.Requirement.Record.removal(of: listed).execute(connection)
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
            try Census.Mention.File.all.of(listed).delete().execute(connection)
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
        }
    }
#endif
