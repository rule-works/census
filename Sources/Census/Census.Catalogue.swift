import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged

extension Census {
    @Coded(nulls: .omitted)
    public struct Catalogue: Hashable, Sendable {
        public let entries: [Entry]
        public var heights: [Census.Height]?

        public init(_ entries: [Entry], heights: [Census.Height]? = nil) {
            self.heights = heights
            func place(_ entry: Entry) -> Int { entry.class.flatMap { Census.Repository.Class.libraries.firstIndex(of: $0) } ?? .max }
            self.entries = entries.sorted { one, other in
                let (low, high) = (place(one), place(other))
                if low != high { return low < high }
                return one.name.lowercased().utf8.lexicographicallyPrecedes(other.name.lowercased().utf8)
            }
        }
    }
}

extension Census.Catalogue {
    public init(
        _ graph: Census.Graph,
        products: [Census.Package.ID: [String]] = [:],
        descriptions: [Census.Package.ID: String] = [:],
        platforms: [Census.Package.ID: [String]] = [:],
        embeddedTargets: [Census.Package.ID: String] = [:],
        unclassed: [Unclassed] = [],
        edges: [Census.Edge]? = nil
    ) {
        let listed =
            graph.nodes.map { (revision: $0.revision, package: $0.package, class: Census.Repository.Class?.some($0.class)) }
            + unclassed.map { (revision: $0.revision, package: $0.package, class: Census.Repository.Class?.none) }
        let edges = edges ?? graph.edges
        var package: [Census.Revision.ID: Census.Package.ID] = [:]
        for node in listed { package[node.revision] = package[node.revision] ?? node.package }
        var takes: [Census.Revision.ID: Set<Census.Package.ID>] = [:]
        var taken: [Census.Revision.ID: Set<Census.Package.ID>] = [:]
        for edge in edges where !edge.gated && edge.source != edge.target {
            guard let source = package[edge.source], let target = package[edge.target] else { continue }
            takes[edge.source, default: []].insert(target)
            taken[edge.target, default: []].insert(source)
        }
        func ordered(_ packages: Set<Census.Package.ID>?) -> [Census.Repository.ID] {
            (packages ?? []).map(\.underlying).sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }.map {
                Census.Repository.ID($0)
            }
        }
        let depths = [Census.Package.ID: Int](depths: package, over: edges)
        let computed = graph.computed
        var seen: Set<Census.Revision.ID> = []
        self.init(
            listed.filter { seen.insert($0.revision).inserted }.map { node in
                Entry(
                    repository: Census.Repository.ID(node.package.underlying),
                    class: node.class,
                    computed: computed[node.revision],
                    depth: Cardinal(UInt(max(0, depths[node.package] ?? 0))),
                    description: descriptions[node.package],
                    platforms: platforms[node.package] ?? [],
                    embeddedTarget: embeddedTargets[node.package],
                    products: (products[node.package] ?? []).sorted {
                        $0.utf8.lexicographicallyPrecedes($1.utf8)
                    },
                    takes: ordered(takes[node.revision]),
                    taken: ordered(taken[node.revision])
                )
            }
        )
    }
}

extension Census.Catalogue {
    public func without(_ hidden: (Census.Repository.ID) -> Bool) -> Self { Self.without(self, hidden) }

    public func filtered(class: Census.Repository.Class? = nil, name: String? = nil, platform: Platform? = nil) -> Self {
        Self.filtered(self, class: `class`, name: name, platform: platform)
    }

    public func entries(of stated: Census.Repository.Class?, orderedBy order: Order = .name) -> [Entry] {
        Self.entries(self, of: stated, orderedBy: order)
    }

    public func entry(of repository: Census.Repository.ID) -> Entry? { Self.entry(self, of: repository) }

    static func without(_ catalogue: Self, _ hidden: (Census.Repository.ID) -> Bool) -> Self {
        Self(
            catalogue.entries.filter { !hidden($0.repository) }.map { entry in
                Entry(
                    repository: entry.repository,
                    class: entry.class,
                    computed: entry.computed,
                    depth: entry.depth,
                    description: entry.description,
                    platforms: entry.platforms,
                    embeddedTarget: entry.embeddedTarget,
                    products: entry.products,
                    takes: entry.takes.filter { !hidden($0) },
                    taken: entry.taken.filter { !hidden($0) }
                )
            },
            heights: catalogue.heights?.filter { !hidden(.init($0.package.underlying.split(separator: "/").prefix(2).joined(separator: "/"))) }
        )
    }

    static func filtered(_ catalogue: Self, class: Census.Repository.Class?, name: String?, platform: Platform?) -> Self {
        let asked = name.map { $0.lowercased() }.flatMap { $0.isEmpty ? nil : $0 }
        return Self(
            catalogue.entries.filter { entry in
                let matchesClass = `class`.map { $0 == entry.class } ?? true
                let matchesPlatform = platform.map { entry.supports($0) } ?? true
                let matchesName =
                    asked.map { query in
                        entry.name.lowercased().contains(query)
                            || (entry.description?.lowercased().contains(query) ?? false)
                            || entry.products.contains { $0.lowercased().contains(query) }
                    } ?? true
                return matchesClass && matchesPlatform && matchesName
            },
            heights: `class` == nil && platform == nil
                ? catalogue.heights?.filter { height in asked.map { height.package.underlying.lowercased().contains($0) } ?? true }
                : nil
        )
    }

    static func entries(_ catalogue: Self, of stated: Census.Repository.Class?, orderedBy order: Order) -> [Entry] {
        let matching = catalogue.entries.filter { $0.class == stated }
        switch order {
        case .name:
            return matching

        case .used:
            return matching.sorted {
                $0.taken.count != $1.taken.count
                    ? $0.taken.count > $1.taken.count
                    : $0.name.lowercased().utf8.lexicographicallyPrecedes($1.name.lowercased().utf8)
            }

        case .depth:
            return matching.sorted {
                $0.depth != $1.depth
                    ? $0.depth < $1.depth
                    : $0.name.lowercased().utf8.lexicographicallyPrecedes($1.name.lowercased().utf8)
            }

        case .products:
            return matching.sorted {
                $0.products.count != $1.products.count
                    ? $0.products.count > $1.products.count
                    : $0.name.lowercased().utf8.lexicographicallyPrecedes($1.name.lowercased().utf8)
            }
        }
    }

    static func entry(_ catalogue: Self, of repository: Census.Repository.ID) -> Entry? {
        catalogue.entries.first { $0.repository.underlying.lowercased() == repository.underlying.lowercased() }
    }
}

extension Census.Catalogue: JSON.Coded {}
