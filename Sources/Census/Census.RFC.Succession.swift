public import Tagged

extension Census.RFC {
    public struct Succession: Hashable, Sendable {
        let links: [Census.RFC: [Link]]

        public init(_ links: [Link]) {
            self.links = Dictionary(grouping: links, by: \.document)
        }
    }
}

extension Census.RFC.Succession {
    public func later(than document: Census.RFC) -> [Census.RFC.Later] {
        var found: [Census.RFC: Census.RFC.Later] = [:]
        for relation in Census.RFC.Relation.allCases {
            let named = Set((links[document] ?? []).filter { $0.relation == relation }.map(\.later)).sorted()
            let followed = named.flatMap { later in
                newest(from: later).map { Census.RFC.Later(document: $0, relation: relation, after: $0 == later ? nil : later) }
            }
            for later in followed.filter({ $0.after == nil }) + followed.filter({ $0.after != nil })
            where later.document != document && found[later.document] == nil {
                found[later.document] = later
            }
        }
        return found.values.sorted { $0.document < $1.document }
    }

    public func relates(_ first: Census.Repository.ID, _ second: Census.Repository.ID) -> Bool { Self.relates(first, second, in: self) }

    public static func relates(_ first: Census.Repository.ID, _ second: Census.Repository.ID, in succession: Self) -> Bool {
        let (one, other) = ([Census.RFC](named: .init(first.underlying)), [Census.RFC](named: .init(second.underlying)))
        guard !one.isEmpty, !other.isEmpty else { return false }
        return one.contains { !replacements(of: $0, in: succession).isDisjoint(with: other) }
            || other.contains { !replacements(of: $0, in: succession).isDisjoint(with: one) }
    }

    static func replacements(of document: Census.RFC, in succession: Self) -> Set<Census.RFC> {
        var found: Set<Census.RFC> = []
        var waiting = [document]
        while let next = waiting.popLast() {
            waiting += (succession.links[next] ?? []).filter { $0.relation == .replaced }.map(\.later).filter { found.insert($0).inserted }
        }
        return found.subtracting([document])
    }

    func newest(from start: Census.RFC) -> [Census.RFC] {
        var newest: [Census.RFC] = []
        var seen: Set<Census.RFC> = [start]
        var waiting = [start]
        while let document = waiting.popLast() {
            let replacements = (links[document] ?? []).filter { $0.relation == .replaced }.map(\.later)
            if replacements.isEmpty { newest.append(document) }
            waiting += replacements.filter { seen.insert($0).inserted }
        }
        return newest.isEmpty ? [start] : newest.sorted()
    }
}
