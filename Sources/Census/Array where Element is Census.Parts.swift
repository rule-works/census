import Package
import Package_Manager_Model
import Tagged

extension Array where Element == Census.Parts {
    public init(parted facts: Census.Revision.Facts, resolved: [Census.Reference.Resolved], users: Census.Part.Users) {
        guard let held = facts.class, Census.Parts.classes.contains(held) else {
            self = []
            return
        }
        let exposed = facts.exposed
        let resolving = Set(resolved.map(\.package))
        var found: [Census.Parts] = []
        for target in facts.targets where target.kind == .regular && exposed.contains(.init(package: target.package, target: target.name)) {
            guard resolving.contains(target.package) else { continue }
            let parts = Self.parts(of: target, in: facts, resolved: resolved, users: users)
            if parts.count > 1 { found.append(.init(package: target.package, target: target.name, parts: parts)) }
        }
        self = found
    }

    static func parts(
        of target: Census.Target,
        in facts: Census.Revision.Facts,
        resolved: [Census.Reference.Resolved],
        users: Census.Part.Users
    ) -> [Census.Part] {
        let package = target.package
        let declared = Set(facts.declarations.filter { $0.package == package }.map(\.path))
        let own = facts.declarations.filter { $0.package == package && $0.target == target.name && $0.kind != .macro }
        func node(_ owner: Census.Declaration.Path, _ member: String) -> String? {
            if owner.components.isEmpty { return member.isEmpty ? nil : member }
            return declared.contains(owner) ? owner.description : "extension " + owner.description
        }
        var parent: [String: String] = [:]
        func root(_ key: String) -> String {
            var current = key
            while let next = parent[current], next != current { current = next }
            var walk = key
            while let next = parent[walk], next != current {
                parent[walk] = current
                walk = next
            }
            return current
        }
        func add(_ key: String) { if parent[key] == nil { parent[key] = key } }
        func link(_ a: String, _ b: String) {
            add(a)
            add(b)
            let (x, y) = (root(a), root(b))
            if x != y { parent[x < y ? y : x] = x < y ? x : y }
        }
        var shown: Set<String> = []
        var filled: Set<String> = []
        var linked: Set<String> = []
        for member in facts.members where member.package == package && member.target == target.name {
            guard let key = node(member.owner, member.name) else { continue }
            add(key)
            shown.insert(key)
            filled.insert(key)
        }
        for reference in resolved where reference.package == package && reference.target == target.name {
            guard reference.declaring.package == package, let source = node(reference.from, reference.member) else { continue }
            let type = reference.type.description
            link(source, type)
            shown.insert(source)
            if source != type { linked.formUnion([source, type]) }
        }
        let types = Set(own.map(\.path.description))
        var enclosing: Set<Census.Declaration.Path> = []
        for path in declared where path.components.count > 1 {
            for length in 1..<path.components.count { enclosing.insert(.init(Swift.Array(path.components.prefix(length)))) }
        }
        for declaration in own {
            let key = declaration.path.description
            if !filled.contains(key), !linked.contains(key), enclosing.contains(declaration.path) { continue }
            add(key)
            shown.insert(key)
        }
        for declaration in own where declaration.kind == .typealias && declaration.path.components.count > 1 {
            let enclosing = Census.Declaration.Path(Swift.Array(declaration.path.components.dropLast()))
            let key = declared.contains(enclosing) ? enclosing.description : "extension " + enclosing.description
            link(declaration.path.description, key)
            if shown.contains(declaration.path.description) { shown.insert(key) }
        }
        var grouped: [String: [String]] = [:]
        for key in shown { grouped[root(key), default: []].append(key) }
        guard grouped.count > 1 else { return [] }
        let declaring = Census.Reference.Declaring(package: package, target: target.name)
        let extended = Set(declared.map(\.description)).subtracting(types)
        let parts = grouped.values.map { keys in
            let sorted = keys.sorted()
            let traced = sorted.filter(types.contains)
            return Census.Part(
                declarations: sorted.map { extended.contains($0) ? "extension " + $0 : $0 },
                users: Census.Part.Users.users(of: traced, in: declaring, from: users),
                isTraced: !traced.isEmpty
            )
        }
        return parts.sorted { lhs, rhs in
            lhs.declarations.count != rhs.declarations.count
                ? lhs.declarations.count > rhs.declarations.count
                : lhs.declarations.lexicographicallyPrecedes(rhs.declarations)
        }
    }
}
