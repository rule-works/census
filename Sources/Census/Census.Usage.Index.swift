import Product_Macro
public import Tagged

extension Census.Usage {
    public struct Index: Sendable {
        private var symbols = Symbols()
        private var held: [Census.Repository.ID: Held] = [:]
        private var left: [Digest] = []
        private var changed: Set<Census.Repository.ID> = []
        private var turn = Turn()
        private var found: [Census.Repository.ID: [Census.Finding]] = [:]

        public private(set) var judged: Set<Census.Repository.ID> = []

        public init() {}
    }
}

extension Census.Usage.Index {
    @Memberwise
    public struct Revision: Hashable, Sendable {
        public let id: Census.Revision.ID
        public let repository: Census.Repository.ID
        public let head: String
        public let isDirty: Bool
    }
}

extension Census.Usage.Index {
    public func holds(_ revision: Revision) -> Bool { !revision.isDirty && held[revision.repository]?.revision == revision }

    public mutating func keep(_ facts: Census.Usage.Facts, of revision: Revision) {
        if let last = held.removeValue(forKey: revision.repository) { left.append(last.digest) }
        held[revision.repository] = .init(revision: revision, digest: .init(facts, in: &symbols))
        changed.insert(revision.repository)
    }

    public mutating func judge(_ repositories: [Census.Usage.Repository], taking traits: Census.Traits) {
        let present = Set(repositories.map(\.id))
        for id in held.keys.filter({ !present.contains($0) }) {
            if let last = held.removeValue(forKey: id) { left.append(last.digest) }
            changed.insert(id)
            found[id] = nil
        }
        let taking = Census.Usage.Taking(traits)
        let last = turn
        turn = .init(repositories, taking: taking, over: held.values.map(\.digest), in: &symbols)
        judged = affected(since: last)
        var judge = Census.Usage.Judge(turn, taking: taking, over: held.mapValues(\.digest), in: symbols, judging: judged)
        for id in judged { found[id] = judge.findings(in: id) }
        for digest in left { symbols.release(digest.symbols) }
        symbols.release(last.symbols)
        left = []
        changed = []
    }

    public func findings(of rules: [Census.Rule]) -> [Census.Finding] {
        rules.flatMap { rule in Census.Rule.ordered(found.values.flatMap { $0.filter { $0.rule == rule } }) }
    }

    private func affected(since last: Census.Usage.Turn) -> Set<Census.Repository.ID> {
        func repository(_ package: Census.Usage.Symbol) -> Census.Repository.ID { Census.Usage.Taking.repository(of: .init(symbols[package])) }
        var moved = changed.union(turn.moved(since: last).map(repository))
        for (id, repository) in turn.repositories where last.repositories[id] != repository { moved.insert(id) }
        var packages: Set<Census.Usage.Symbol> = []
        for graph in [turn.graph, last.graph] {
            for unit in graph.units where moved.contains(repository(unit.package)) {
                for near in graph.below(unit) + graph.above(unit) { packages.insert(near.package) }
            }
        }
        for digest in left + changed.compactMap({ held[$0]?.digest }) { packages.formUnion(digest.written.map(\.declaring.package)) }
        var affected = moved.union(packages.map(repository))
        affected.formUnion(turn.unread.symmetricDifference(last.unread))
        let required = turn.changed(since: last)
        let associated = turn.associated.symmetricDifference(last.associated)
        for (id, held) in held where !affected.contains(id) {
            if held.digest.inherited.contains(where: { required.contains($0.type) }) || held.digest.members.contains(where: { $0.last.map(required.contains) ?? false })
                || held.digest.declarations.contains(where: { $0.last.map(associated.contains) ?? false })
            {
                affected.insert(id)
            }
        }
        return affected.filter { held[$0] != nil }
    }
}
