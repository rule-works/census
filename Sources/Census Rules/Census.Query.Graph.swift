#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Graph: Sendable {
            public let run: Census.Run.ID

            public init(of run: Census.Run.ID) {
                self.run = run
            }
        }
    }

    extension Census.Query.Graph: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Graph {
            .init(
                nodes: try Census.Graph.nodes(of: run).fetch.all(connection, maximum: Census.Bound.run).compactMap(Census.Node.init),
                edges: try Census.Graph.edges(of: run).fetch.all(connection, maximum: Census.Bound.run).map(Census.Edge.init),
                candidates: try Census.Graph.candidates(of: run).fetch.all(connection, maximum: Census.Bound.run).map(Census.Candidate.init),
                uses: try Census.Graph.uses(of: run).fetch.all(connection, maximum: Census.Bound.run).map(Census.Use.init),
                executions: try Census.Graph.executions(of: run).fetch.all(connection, maximum: Census.Bound.run).map(Census.Edge.init)
            )
        }
    }
#endif
