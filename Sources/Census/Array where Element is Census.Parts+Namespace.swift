import Cardinal
import Package
import Tagged

extension Array where Element == Census.Parts {
    static func calling(
        in facts: Census.Revision.Facts,
        of target: Census.Target,
        resolved: [Census.Reference.Resolved]
    ) -> Set<Census.Body.Name> {
        let functions = Self.functions(in: facts, of: target)
        guard !functions.isEmpty else { return [] }
        var called: [Census.Body.Name: Cardinal] = [:]
        for call in facts.calls where call.package == target.package && call.target == target.name {
            let body = Census.Body(package: call.package, target: call.target, owner: call.from, member: call.member)
            for length in call.from.components.indices {
                let namespace = Census.Declaration.Path(Swift.Array(call.from.components.prefix(length)))
                guard functions[namespace]?.contains(call.name) == true else { continue }
                called[.init(body: body, type: namespace), default: .zero] += call.count
            }
        }
        for reference in resolved where reference.position == .body && reference.declaring.package == target.package {
            let body = Census.Body(package: reference.package, target: reference.target, owner: reference.from, member: reference.member)
            let name = Census.Body.Name(body: body, type: reference.type)
            guard let left = called[name] else { continue }
            called[name] = left >= reference.count ? left.subtract.saturating(reference.count) : nil
        }
        return Set(called.keys)
    }

    static func functions(
        in facts: Census.Revision.Facts,
        of target: Census.Target
    ) -> [Census.Declaration.Path: Set<String>] {
        var functions: [Census.Declaration.Path: Set<String>] = [:]
        for declaration in facts.declarations where declaration.package == target.package && declaration.target == target.name {
            if declaration.kind == .enum, declaration.cases == 0 { functions[declaration.path] = [] }
        }
        for member in facts.members where member.package == target.package && member.target == target.name {
            if member.isStatic, member.kind == .func { functions[member.owner]?.insert(member.name) }
        }
        for member in facts.members where member.package == target.package && !member.isStatic { functions[member.owner] = nil }
        return functions.filter { !$0.value.isEmpty }
    }

    static func linking(
        _ calls: [(source: String, namespace: String)],
        needing needed: [String: Set<Census.Package.ID>],
        in groups: [String: String]
    ) -> [(source: String, namespace: String)] {
        var holders: [Census.Package.ID: Set<String>] = [:]
        for (key, group) in groups {
            for package in needed[key] ?? [] { holders[package, default: []].insert(group) }
        }
        let alone = Set(holders.values.filter { $0.count == 1 }.joined())
        let sizes = groups.reduce(into: [String: Int]()) { $0[$1.value, default: 0] += 1 }
        return calls.filter { source, namespace in
            guard let group = groups[source], alone.contains(group), let held = groups[namespace] else { return true }
            return sizes[held] == 1
        }
    }
}
