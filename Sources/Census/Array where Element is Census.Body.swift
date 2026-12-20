import Package
import Package_Manager_Model
import Tagged

extension Array where Element == Census.Body {
    public init(general facts: Census.Revision.Facts, resolved: [Census.Reference.Resolved], uses: Census.Body.Uses) {
        guard let held = facts.class, Census.Body.classes.contains(held) else {
            self = []
            return
        }
        let own = Set(facts.packages.map(\.id))
        let tests = Set(facts.targets.filter { $0.kind == .test }.map { Census.Revision.Exposed(package: $0.package, target: $0.name) })
        let declared = Set(facts.declarations.map(\.path.description))
        let identifier = Self.identifier(of: facts.revision.repository.id)
        var named: [Census.Body: Set<Census.Package.ID>] = [:]
        var owned: Set<Census.Body> = []
        for reference in resolved where own.contains(reference.package) && !reference.member.isEmpty {
            let body = Census.Body(package: reference.package, target: reference.target, owner: reference.from, member: reference.member)
            if own.contains(reference.declaring.package) {
                guard reference.position != .thrown else { continue }
                owned.insert(body)
            } else {
                named[body, default: []].insert(reference.declaring.package)
            }
        }
        var bodies: [Census.Body] = []
        var seen: Set<Census.Body> = []
        for member in facts.members where member.hasLogic {
            guard !tests.contains(.init(package: member.package, target: member.target)) else { continue }
            let body = Census.Body(package: member.package, target: member.target, owner: member.owner, member: member.name)
            guard !owned.contains(body), seen.insert(body).inserted else { continue }
            if !member.isStatic, Self.isDeclared(member.owner, in: declared) { continue }
            if Self.isNamed(member.name, for: identifier) { continue }
            if member.isInExtension, Self.binds(member, in: facts.extensions, to: declared) { continue }
            let highest = Census.Body.Uses.highest(of: named[body] ?? [], in: uses)
            bodies.append(.init(package: body.package, target: body.target, owner: body.owner, member: body.member, highest: highest))
        }
        self = bodies
    }
}

extension Array where Element == Census.Body {
    static func binds(_ member: Census.Member, in extensions: [Census.Extension], to declared: Set<String>) -> Bool {
        let holding = extensions.filter {
            $0.package == member.package && $0.target == member.target && $0.file == member.file && $0.extended == member.owner
                && $0.line <= member.line
        }
        guard let nearest = holding.max(by: { $0.line < $1.line }) else { return false }
        if !nearest.conformances.isEmpty, isDeclared(nearest.extended, in: declared) { return true }
        let written = nearest.requirements.split { !($0.isLetter || $0.isNumber || $0 == "_" || $0 == ".") }.map(String.init)
        return written.contains { name in declared.contains(name) || declared.contains { $0.hasSuffix("." + name) } }
    }

    static func isDeclared(_ path: Census.Declaration.Path, in declared: Set<String>) -> Bool {
        let components = path.components
        return components.indices.contains { declared.contains(components[...$0].joined(separator: ".")) }
    }

    static func identifier(of repository: Census.Repository.ID) -> String {
        let name = repository.underlying.split(separator: "/").last.map(String.init) ?? repository.underlying
        let words = name.split { !($0.isLetter || $0.isNumber) }.map(String.init)
        guard let first = words.first else { return "" }
        return first.lowercased() + words.dropFirst().map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined()
    }

    static func isNamed(_ member: String, for identifier: String) -> Bool {
        guard !identifier.isEmpty, member.hasPrefix(identifier) else { return false }
        guard let next = member.dropFirst(identifier.count).first else { return true }
        return next.isUppercase || next == "("
    }
}
