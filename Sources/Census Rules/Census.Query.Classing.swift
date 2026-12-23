#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    import Product_Macro
    public import SQL
    import Standard_Library_Extensions
    public import Tagged

    extension Census.Query {
        @Memberwise
        public struct Classing: Sendable {
            public let run: Census.Run.ID
        }
    }

    extension Census.Query.Classing: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Swift.Void {
            let stated = try Census.Graph.nodes(of: run).fetch.all(connection, maximum: Census.Bound.run).compactMap(Census.Node.init)
            let unclassed = try Census.Graph.unclassed(of: run).fetch.all(connection, maximum: Census.Bound.run)
            let graph = Census.Graph(
                nodes: stated + unclassed.map { .init(revision: .init($0.revision), package: .init($0.package), class: .composition) },
                edges: try Census.Graph.catalogued(of: run).fetch.all(connection, maximum: Census.Bound.run).map(Census.Edge.init),
                candidates: [],
                executions: try Census.Graph.catalogued(of: run, through: .executed).fetch.all(connection, maximum: Census.Bound.run).map(Census.Edge.init)
            )
            var held: [Census.Revision.ID: Census.Repository.Class] = [:]
            for node in stated { held[node.revision] = node.class }
            var changed: [Census.Repository.Class: [Swift.Int]] = [:]
            for (revision, found) in graph.computed where held[revision].map(Census.Repository.Class.computed.contains) ?? true && held[revision] != found {
                changed[found, default: []].append(revision.underlying)
            }
            try (changed[.atom] ?? []).sorted().forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.Error) in
                try Census.Revision.Record.classing(Swift.Array(chunk), as: .atom).execute(connection)
            }
            try (changed[.composition] ?? []).sorted().forEach(maximum: SQL::SQL.Batch.maximum) { chunk throws(ISO.`9075`.Error) in
                try Census.Revision.Record.classing(Swift.Array(chunk), as: .composition).execute(connection)
            }
        }
    }
#endif
