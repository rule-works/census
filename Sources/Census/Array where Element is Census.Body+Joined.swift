import Package
import Tagged

extension Array where Element == Census.Body {
    static func joined(
        in facts: Census.Revision.Facts,
        named: [Census.Body: Set<Census.Package.ID>],
        owned: Set<Census.Body>
    ) -> [Census.Body: Set<Census.Package.ID>] {
        func body(_ member: Census.Member) -> Census.Body {
            .init(package: member.package, target: member.target, owner: member.owner, member: member.name)
        }
        let stored = Set(facts.members.filter { $0.isStored && !$0.isStatic }.map(body))
        var read: [Census.Body: Set<Census.Body>] = [:]
        for call in facts.calls {
            let caller = Census.Body(package: call.package, target: call.target, owner: call.from, member: call.member)
            read[caller, default: []].insert(.init(package: call.package, target: call.target, owner: call.from, member: call.name))
        }
        var taken: [Census.Package.ID: Set<String>] = [:]
        for dependency in facts.dependencies { taken[dependency.package, default: []].insert(dependency.identity.underlying.lowercased()) }
        let conforming = Set(facts.declarations.filter { !$0.inherits.isEmpty }.map(\.path))
        var joined: [Census.Body: Set<Census.Package.ID>] = [:]
        for member in facts.members where member.hasLogic && !member.isStatic && !member.isStored && !member.isMutating && member.kind != .`init` {
            guard member.isInExtension || !conforming.contains(member.owner) else { continue }
            let key = body(member)
            guard let properties = read[key], properties.isSubset(of: stored), properties.isDisjoint(with: owned) else { continue }
            let packages = properties.reduce(into: Set<Census.Package.ID>()) { $0.formUnion(named[$1] ?? []) }
                .filter { package in
                    guard let identity = package.underlying.split(separator: "/").last else { return false }
                    return taken[member.package]?.contains(identity.lowercased()) ?? false
                }
            if packages.count > 1 { joined[key] = packages }
        }
        return joined
    }
}
