import Package
import Tagged

extension Array where Element == Census.Finding {
    public init(
        _ rule: Census.Rule,
        of places: [Census.Passage.Place],
        over lower: Census.Passage.Lower = .none,
        remedies: Census.Finding.Remedies? = nil
    ) {
        let remedies = remedies ?? .init(lower: lower)
        let kind: Census.Passage.Kind = rule == .sharedNumber ? .number : .statements
        var held: [Census.Passage.Digest: Set<Census.Passage.Place>] = [:]
        for place in places where place.passage.kind == kind { held[place.passage.digest, default: []].insert(place) }
        var found: [Census.Passage.Holder: Set<Census.Passage.Holder>] = [:]
        for (digest, group) in held where group.count > 1 {
            for place in group {
                let others = group.filter { other in
                    guard other != place else { return false }
                    switch rule {
                    case .repeatedPassage: return other.repository == place.repository
                    case .lowerPassage: return other.repository != place.repository && Census.Passage.Lower.holds(other.passage.package, under: place.passage.package, in: lower)

                    case .sharedPassage:
                        return other.repository != place.repository && !Census.Passage.Lower.holds(other.passage.package, under: place.passage.package, in: lower)
                            && !Census.Passage.Lower.holds(place.passage.package, under: other.passage.package, in: lower)

                    default: return other.repository != place.repository
                    }
                }
                guard !others.isEmpty else { continue }
                let number = kind == .number ? digest : ""
                found[.init(place, number: number), default: []].formUnion(others.map { .init($0, number: number) })
            }
        }
        self = found.map { place, others in
            let named = Census.Part.listed(others.map(Census.Passage.Holder.name).sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) })
            let subject = "\(place.target): \(place.declaration)"
            let detail =
                switch rule {
                case .repeatedPassage: "\(subject) repeats statements of \(named)"
                case .lowerPassage: "\(subject) has statements a package it takes has: \(named)"
                case .sharedNumber: "\(subject) writes the number 0x\(place.number), as does \(named)"
                default: "\(subject) shares statements with \(named)"
                }
            let remedy = remedies.remedy(
                for: .init(package: place.package, target: place.target, declaration: place.declaration),
                over: others.map { .init(package: $0.package, target: $0.target, declaration: $0.declaration) }
            )
            return .init(rule: rule, package: place.package, detail: detail, remedy: remedy)
        }
    }
}
