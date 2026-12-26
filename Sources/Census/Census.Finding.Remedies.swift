import Package
import Tagged

extension Census.Finding {
    public struct Remedies: Sendable {
        let lower: Census.Passage.Lower
        let members: [Census.Finding.Remedies.Holder: [Census.Member]]
        let protocols: Census.Finding.Remedies.Protocols
        let dropped: [Census.Package.ID: String]
        let takers: [Census.Package.ID: Int]

        public init(
            lower: Census.Passage.Lower = .none,
            members: [Census.Member] = [],
            declarations: [Census.Declaration] = [],
            extensions: [Census.Extension] = [],
            copies: [Census.Copy] = []
        ) {
            self.lower = lower
            var held: [Holder: [Census.Member]] = [:]
            for member in members {
                held[.init(member), default: []].append(member)
            }
            self.members = held
            protocols = .init(declarations: declarations, extensions: extensions, members: members)
            var takers: [Census.Package.ID: Int] = [:]
            for taken in lower.reached.values {
                for package in taken { takers[package, default: 0] += 1 }
            }
            self.takers = takers
            dropped = Self.dropped(copies, takers: takers)
        }
    }
}

extension Census.Finding.Remedies {
    public static let none = Self()

    static func dropped(_ copies: [Census.Copy], takers: [Census.Package.ID: Int]) -> [Census.Package.ID: String] {
        var holding: [Census.Copy.Body: Set<Census.Package.ID>] = [:]
        var bodies: [Census.Package.ID: Set<Census.Copy>] = [:]
        for copy in copies {
            holding[copy.body, default: []].insert(copy.package)
            bodies[copy.package, default: []].insert(copy)
        }
        var mostly: [Census.Package.ID: [Census.Package.ID: Int]] = [:]
        for (package, own) in bodies where takers[package] == nil {
            var shared: [Census.Package.ID: Int] = [:]
            for body in own {
                for other in holding[body.body] ?? [] where other != package {
                    shared[other, default: 0] += 1
                }
            }
            mostly[package] = shared.filter { $0.value * 10 >= own.count * 9 }
        }
        var dropped: [Census.Package.ID: String] = [:]
        for (package, others) in mostly {
            let decided = others.filter { mostly[$0.key]?[package] == nil }
            guard let most = decided.values.max() else { continue }
            let named = decided.filter { $0.value == most }.keys.map(\.underlying)
                .sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
            dropped[package] =
                "\(most) of its \(bodies[package]?.count ?? 0) bodies are copies of \(named.joined(separator: ", ")), and no package takes it"
        }
        return dropped
    }

    func remedy(ofBody upper: Holder, over others: some Swift.Sequence<Holder>) -> Census.Finding.Remedy {
        let others = Array(others)
        let found = remedy(for: upper, over: others)
        if found.kind == .drop { return found }
        let own = members[upper] ?? []
        if let required = own.first(where: { protocols.require($0) && protocols.declares($0) }) {
            guard Census.Finding.Remedies.Protocols.equalities.contains(required.name) else {
                return .init(kind: .nothing, named: Census.Finding.Remedy.requirement)
            }
            switch required.isSynthesizable {
            case true?: return .init(kind: .declare, named: "the compiler writes this body")
            case false?: return .init(kind: .nothing, named: Census.Finding.Remedy.requirement)
            case nil: return found.kind == .nothing ? .init(kind: .nothing, named: Census.Finding.Remedy.unread) : found
            }
        }
        let apart =
            !own.isEmpty
            && others.allSatisfy { other in
                let theirs = members[other] ?? []
                return !theirs.isEmpty
                    && own.allSatisfy { mine in theirs.allSatisfy { Census.Platforms.disjoint(mine.condition, $0.condition) } }
            }
        return apart ? .init(kind: .nothing, named: Census.Finding.Remedy.platforms) : found
    }

    func remedy(for upper: Holder, over others: some Swift.Sequence<Holder>) -> Census.Finding.Remedy {
        if let reason = dropped[upper.package] { return .init(kind: .drop, named: reason) }
        var candidates = others.filter { Census.Passage.Lower.holds($0.package, under: upper.package, in: lower) }
        guard !candidates.isEmpty else { return .init(kind: .nothing, named: "no copy is in a package this one takes") }
        let own = members[upper] ?? []
        guard !own.contains(where: protocols.require) else { return .init(kind: .nothing, named: "a protocol requires the member") }
        candidates = candidates.filter { candidate in
            let theirs = members[candidate] ?? []
            guard !own.isEmpty, !theirs.isEmpty else { return true }
            return own.contains { mine in theirs.contains { !Census.Platforms.disjoint(mine.condition, $0.condition) } }
        }
        guard !candidates.isEmpty else {
            return .init(kind: .nothing, named: "the copies are compiled for different platforms")
        }
        let lowest = candidates.filter { candidate in
            !candidates.contains { Census.Passage.Lower.holds($0.package, under: candidate.package, in: lower) }
        }
        let visible = lowest.filter { (members[$0] ?? []).contains { $0.access == .public } }
        let pool = visible.isEmpty ? lowest : visible
        func rank(_ holder: Holder) -> (Int, Int) {
            (lower.reached[holder.package]?.count ?? 0, -(takers[holder.package] ?? 0))
        }
        guard let best = pool.map(rank).min(by: <) else { return .init(kind: .nothing, named: "no copy is lower than the others") }
        let named = Set(pool.filter { rank($0) == best }.map(\.named)).sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
        return .init(kind: visible.isEmpty ? .open : .call, named: Census.Part.listed(named))
    }
}
