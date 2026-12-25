import Cardinal
import Package
import Package_Manager_Model
import Tagged

extension Array where Element == Census.Body {
    public init(general facts: Census.Revision.Facts, resolved: [Census.Reference.Resolved], uses: Census.Body.Uses) {
        self = Self.found(general: facts, resolved: resolved).map { found in
            let highest = Census.Body.Uses.highest(of: found.named, in: uses)
            let body = found.body
            return .init(package: body.package, target: body.target, owner: body.owner, member: body.member, highest: highest)
        }
    }
}

extension Array where Element == Census.Body {
    static func found(
        general facts: Census.Revision.Facts,
        resolved: [Census.Reference.Resolved]
    ) -> [(body: Census.Body, member: Census.Member, named: Set<Census.Package.ID>)] {
        let own = Set(facts.packages.map(\.id))
        let tests = Set(facts.targets.filter { $0.kind == .test }.map { Census.Revision.Exposed(package: $0.package, target: $0.name) })
        let declared = Set(facts.declarations.map(\.path.description))
        let identifier = Self.identifier(of: facts.revision.repository.id)
        var named: [Census.Body: Set<Census.Package.ID>] = [:]
        var owned: Set<Census.Body> = []
        var constants = Self.constants(read: facts, declared: declared)
        for reference in resolved where own.contains(reference.package) && !reference.member.isEmpty {
            let body = Census.Body(package: reference.package, target: reference.target, owner: reference.from, member: reference.member)
            if own.contains(reference.declaring.package) {
                guard reference.position != .thrown else { continue }
                let name = Census.Body.Name(body: body, type: reference.type)
                if reference.position == .body, let left = constants[name], left >= reference.count {
                    constants[name] = left.subtract.saturating(reference.count)
                    continue
                }
                owned.insert(body)
            } else {
                named[body, default: []].insert(reference.declaring.package)
            }
        }
        let joined = Self.joined(in: facts, named: named, owned: owned)
        var bodies: [(body: Census.Body, member: Census.Member, named: Set<Census.Package.ID>)] = []
        var seen: Set<Census.Body> = []
        for member in facts.members where member.hasLogic {
            guard !tests.contains(.init(package: member.package, target: member.target)) else { continue }
            let body = Census.Body(package: member.package, target: member.target, owner: member.owner, member: member.name)
            guard !member.isWrittenOut, !owned.contains(body), seen.insert(body).inserted else { continue }
            if !member.isStatic, joined[body] == nil, Self.isDeclared(member.owner, in: declared) { continue }
            if Self.isNamed(member.name, for: identifier) { continue }
            if member.isInExtension, Self.binds(member, in: facts.extensions, to: declared) { continue }
            bodies.append((body, member, (named[body] ?? []).union(joined[body] ?? [])))
        }
        return bodies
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
        let name = repository.publisher(before: "-publications") ?? repository.publisher(before: "-api") ?? repository.name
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

extension Array where Element == Census.Body {
    static func constants(read facts: Census.Revision.Facts, declared: Set<String>) -> [Census.Body.Name: Cardinal] {
        var held: [String: Set<Census.Declaration.Path>] = [:]
        let named = Self.suffixes(of: declared)
        for member in facts.members where member.kind == .let && member.isStored && member.isStatic && !member.hasLogic {
            guard !member.result.contains("["), !member.result.contains("<") else { continue }
            let written = member.result.split { !($0.isLetter || $0.isNumber || $0 == "_" || $0 == ".") }.map(String.init)
            guard member.isLiteral || !written.isEmpty && !written.contains(where: { $0 == "Self" || named.contains($0) }) else { continue }
            held[member.name, default: []].insert(member.owner)
        }
        guard !held.isEmpty else { return [:] }
        var read: [Census.Body.Name: Cardinal] = [:]
        for call in facts.calls {
            guard let owners = held[call.name] else { continue }
            let body = Census.Body(package: call.package, target: call.target, owner: call.from, member: call.member)
            for owner in owners { read[.init(body: body, type: owner), default: .zero] += call.count }
        }
        return read
    }

    static func suffixes(of declared: Set<String>) -> Set<String> {
        var suffixes: Set<String> = []
        for path in declared {
            var rest = Substring(path)
            suffixes.insert(path)
            while let dot = rest.firstIndex(of: ".") {
                rest = rest[rest.index(after: dot)...]
                suffixes.insert(String(rest))
            }
        }
        return suffixes
    }
}
