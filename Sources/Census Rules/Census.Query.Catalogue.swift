#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL
    public import Tagged

    extension Census.Query {
        public struct Catalogue: Sendable {
            public let run: Census.Run.ID
            public let graph: Census.Graph

            public init(of run: Census.Run.ID, graph: Census.Graph) {
                self.run = run
                self.graph = graph
            }
        }
    }

    extension Census.Query.Catalogue: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Catalogue {
            var products: [Census.Package.ID: [Swift.String]] = [:]
            for row in try Census.Catalogue.products(of: run).fetch.all(connection, maximum: Census.Bound.run) {
                products[Census.Package.ID(row.package), default: []].append(row.name)
            }
            var descriptions: [Census.Package.ID: Swift.String] = [:]
            for (package, description) in try Census.Revision.Record.descriptions(in: run).fetch.all(connection, maximum: Census.Bound.run) {
                if let description { descriptions[Census.Package.ID(package)] = description }
            }
            var placementsByRepository: [Swift.String: Census.Placement.Record] = [:]
            for placement in try Census.Placement.Record.fetch.all(connection, maximum: Census.Bound.run) {
                placementsByRepository["\(placement.owner)/\(placement.name.lowercased())"] = placement
            }
            var platforms: [Census.Package.ID: [Swift.String]] = [:]
            var embeddedTargets: [Census.Package.ID: Swift.String] = [:]
            let unclassed = try Census.Graph.unclassed(of: run).fetch.all(connection, maximum: Census.Bound.run).map {
                Census.Catalogue.Unclassed(revision: .init($0.revision), package: .init($0.package))
            }
            let edges = unclassed.isEmpty ? graph.edges : try Census.Graph.catalogued(of: run).fetch.all(connection, maximum: Census.Bound.run).map(Census.Edge.init)
            for node in graph.nodes.map(\.package) + unclassed.map(\.package) {
                guard let placement = placementsByRepository[node.underlying.lowercased()] else { continue }
                if let description = placement.description {
                    descriptions[node] = description
                }
                if let stated = placement.platforms {
                    platforms[node] = stated.split(separator: ",").map(Swift.String.init)
                }
                if let target = placement.embeddedTarget {
                    embeddedTargets[node] = target
                }
            }
            return Census.Catalogue(
                graph,
                products: products,
                descriptions: descriptions,
                platforms: platforms,
                embeddedTargets: embeddedTargets,
                unclassed: unclassed,
                edges: edges
            )
        }
    }
#endif
