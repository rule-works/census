#if Store
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_Call_Level_Interface
    public import SQL
    import Tagged

    extension Census.Query {
        public struct Dating: Sendable {
            public let question: Census.Age.Question

            public init(question: Census.Age.Question) {
                self.question = question
            }
        }
    }

    extension Census.Query.Dating: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Age {
            let dated: Census.Run?
            if let asked = question.run {
                dated = try Census.Run.Record.identified(asked).fetch.one(connection).map(Census.Run.init)
            } else {
                dated = try Census.Query.Newest().run(connection)
            }
            var facts: [Census.Age.Fact] = []
            if let repository = question.repository {
                if let held = try Census.Interface.Record.of(repository.underlying.lowercased()).fetch.one(connection),
                    let head = Git.Object.ID(rawValue: held.head)
                {
                    facts.append(.init(repository: repository, source: .interface, head: head, at: held.at))
                }
                for count in try Census.Query.Lints(repository: repository, tool: nil).run(connection) {
                    facts.append(.init(repository: count.repository, source: .lint, tool: count.tool, head: count.head, at: count.at))
                }
                for check in try Census.Check.newest(.init(repository: repository, kind: nil, state: nil), on: connection) {
                    facts.append(.init(repository: check.repository, source: .check, kind: check.kind, head: check.head, at: check.at))
                }
            }
            return Census.Age(run: dated, facts: facts)
        }
    }
#endif
