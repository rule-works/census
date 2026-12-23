import Package
import Package_Manager_Model
import Tagged

extension Array where Element == Census.Copy {
    public init(copied facts: Census.Revision.Facts) {
        let tests = Set(facts.targets.filter { $0.kind == .test }.map { Census.Revision.Exposed(package: $0.package, target: $0.name) })
        var copies: [Census.Copy] = []
        var seen: Set<Census.Copy> = []
        for member in facts.members where !member.digest.underlying.isEmpty {
            guard !tests.contains(.init(package: member.package, target: member.target)) else { continue }
            let declaration = member.owner.components.isEmpty ? member.name : "\(member.owner).\(member.name)"
            let copy = Census.Copy(package: member.package, target: member.target, declaration: declaration, digest: member.digest, words: member.words)
            if seen.insert(copy).inserted { copies.append(copy) }
        }
        self = copies
    }
}
