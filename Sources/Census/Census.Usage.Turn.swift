import Tagged

extension Census.Usage {
    struct Turn: Sendable {
        var repositories: [Census.Repository.ID: Repository] = [:]
        var unread: Set<Census.Repository.ID> = []
        var graph: Graph = .none
        var requirements: [Symbol: Set<Symbol>] = [:]
        var associated: Set<Symbol> = []
        var symbols: Set<Symbol> = []
    }
}

extension Census.Usage.Turn {
    static let associated: Set<String> = ["Element", "Iterator", "Index", "SubSequence", "Indices", "ID", "RawValue", "Body", "Failure", "AsyncIterator"]

    init(_ repositories: [Census.Usage.Repository], taking: Census.Usage.Taking, over digests: [Census.Usage.Digest], in symbols: inout Census.Usage.Symbols) {
        for repository in repositories { self.repositories[repository.id] = repository }
        unread = taking.unread(among: repositories)
        for name in Self.associated { associated.insert(symbols.hold(name, for: &self.symbols)) }
        var edges: [Census.Usage.Unit: Set<Census.Usage.Unit>] = [:]
        for (source, target) in taking.edges() {
            edges[symbols.hold(source, for: &self.symbols), default: []].insert(symbols.hold(target, for: &self.symbols))
        }
        graph = .init(units: digests.lazy.flatMap(\.kinds.keys), edges: edges)
        var protocols: Set<Census.Usage.Symbol> = []
        for digest in digests {
            associated.formUnion(digest.associated)
            for declaration in digest.declarations where declaration.kind == .protocol {
                if let last = declaration.last { protocols.insert(last) }
            }
        }
        for digest in digests {
            for member in digest.members {
                guard let last = member.last, protocols.contains(last) else { continue }
                requirements[last, default: []].insert(member.base)
            }
        }
    }

    func changed(since last: Self) -> Set<Census.Usage.Symbol> {
        Set(requirements.keys).union(last.requirements.keys).filter { requirements[$0] != last.requirements[$0] }
    }

    func moved(since last: Self) -> Set<Census.Usage.Symbol> {
        var packages: Set<Census.Usage.Symbol> = []
        for unit in Set(graph.units).union(last.graph.units) where graph.edges(of: unit) != last.graph.edges(of: unit) { packages.insert(unit.package) }
        return packages
    }
}
