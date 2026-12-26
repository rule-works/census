import Package
import Package_Manager_Model
import Tagged

extension Array where Element == Census.Parts {
    public init(
        parted facts: Census.Revision.Facts,
        resolved: [Census.Reference.Resolved],
        users: Census.Part.Users,
        beneath: Census.Part.Beneath = .init([]),
        written: Set<Census.Parts.Written> = []
    ) {
        let exposed = facts.exposed
        let resolving = Set(resolved.map(\.package))
        var found: [Census.Parts] = []
        for target in facts.targets where target.kind == .regular && exposed.contains(.init(package: target.package, target: target.name)) {
            guard resolving.contains(target.package) else { continue }
            let parts = Self.parts(of: target, in: facts, resolved: resolved, users: users, beneath: beneath, written: written)
            if parts.count > 1 { found.append(.init(package: target.package, target: target.name, parts: parts)) }
        }
        self = found
    }

    static func isUnlabelled(_ member: Census.Member) -> Bool {
        member.kind == .`init` && !member.name.dropFirst("init(".count).contains(where: \.isLetter)
    }

    static func names(_ written: String, _ owner: Census.Declaration.Path) -> Bool {
        let written = written.split(separator: ".").map(String.init)
        let owner = owner.components
        guard !written.isEmpty, !owner.isEmpty else { return false }
        let count = Swift.min(written.count, owner.count)
        return written.suffix(count).elementsEqual(owner.suffix(count))
    }

    static func encloses(_ namespace: String, _ keys: Set<String>) -> Bool {
        let others = keys.filter { $0 != namespace && !$0.hasPrefix("extension ") }
        return !others.isEmpty && others.allSatisfy { $0.hasPrefix(namespace + ".") }
    }

    static func parts(
        of target: Census.Target,
        in facts: Census.Revision.Facts,
        resolved: [Census.Reference.Resolved],
        users: Census.Part.Users,
        beneath: Census.Part.Beneath,
        written: Set<Census.Parts.Written>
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
        let calling = Self.calling(in: facts, of: target, resolved: resolved)
        var called: [(source: String, namespace: String)] = []
        for reference in resolved where reference.package == package && reference.target == target.name {
            guard reference.declaring.package == package, let source = node(reference.from, reference.member) else { continue }
            let type = reference.type.description
            let body = Census.Body(package: package, target: target.name, owner: reference.from, member: reference.member)
            if reference.position == .body, calling.contains(.init(body: body, type: reference.type)) {
                add(source)
                add(type)
                called.append((source, type))
            } else {
                link(source, type)
            }
            shown.insert(source)
            if source != type { linked.formUnion([source, type]) }
        }
        let here = Set(own.map(\.path))
        var callable: [String: [(key: String, member: Census.Member)]] = [:]
        for member in facts.members where member.package == package && member.target == target.name {
            guard member.owner.components.isEmpty || !here.contains(member.owner) else { continue }
            guard let key = node(member.owner, member.name) else { continue }
            callable[member.name, default: []].append((key, member))
        }
        for call in facts.calls where call.package == package && call.target == target.name {
            guard let source = node(call.from, call.member) else { continue }
            for (key, member) in callable[call.name] ?? [] where key != source {
                if Self.isUnlabelled(member), !Self.names(call.type, member.owner) { continue }
                if member.access == .private || member.access == .fileprivate, member.file != call.file { continue }
                link(source, key)
                shown.insert(source)
                linked.formUnion([source, key])
            }
        }
        let owners = facts.members.filter { $0.package == package && $0.target == target.name }.map(\.owner)
        for owner in Set(owners) where owner.components.count > 1 && !declared.contains(owner) {
            let enclosing = Census.Declaration.Path(Swift.Array(owner.components.dropLast()))
            guard declared.contains(enclosing) else { continue }
            link("extension " + owner.description, enclosing.description)
            linked.formUnion(["extension " + owner.description, enclosing.description])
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
        for declaration in own where declaration.kind == .typealias && declaration.path.components.count == 1 {
            let key = declaration.path.description
            let named = Census.Declaration.Path(aliased: declaration.aliased).description
            guard named != key, types.contains(named) else { continue }
            link(key, named)
            if !shown.contains(named) { shown.remove(key) }
        }
        let writing = written.filter { $0.package == package && $0.target == target.name }
        for names in Dictionary(grouping: writing, by: \.expansion).values.map({ Set($0.map(\.name)) }) {
            let keys = shown.filter { names.contains(String($0.prefix { $0 != "(" })) }
            guard let first = keys.first else { continue }
            for key in keys { link(first, key) }
        }
        var needed: [String: Set<Census.Package.ID>] = [:]
        var taken: [String: Set<Census.Reference.Declaring>] = [:]
        var peer: [Census.Declaration.Path: Set<Census.Package.ID>] = [:]
        for reference in resolved where reference.package == package && reference.target == target.name {
            if reference.position == .extension, reference.declaring.package != package || reference.declaring.target != target.name {
                peer[reference.type, default: []].insert(reference.declaring.package)
            }
            guard reference.declaring.package != package else { continue }
            if let source = node(reference.from, reference.member) {
                needed[source, default: []].insert(reference.declaring.package)
                taken[source, default: []].insert(reference.declaring)
            }
        }
        if !called.isEmpty {
            let groups = [String: String](uniqueKeysWithValues: shown.map { ($0, root($0)) })
            for (source, namespace) in Self.linking(called, needing: needed, in: groups) { link(source, namespace) }
        }
        var grouped: [String: [String]] = [:]
        for key in shown { grouped[root(key), default: []].append(key) }
        let stateful = Set(
            facts.members
                .filter { $0.package == package && $0.target == target.name && !$0.isStatic && !($0.kind == .`init` && $0.name == "init()") }
                .map(\.owner.description)
        )
        for (group, keys) in grouped
        where keys.count == 1 && types.contains(keys[0]) && !stateful.contains(keys[0]) && Self.encloses(keys[0], shown) {
            grouped[group] = nil
        }
        let expanded = Set(writing.map(\.name))
        for (group, keys) in grouped where keys.allSatisfy({ expanded.contains(String($0.prefix { $0 != "(" })) }) {
            grouped[group] = nil
        }
        guard grouped.count > 1 else { return [] }
        let placement = Census.Part.Placement(
            repository: facts.revision.repository.id,
            package: package,
            declared: declared,
            types: types,
            extended: Set(facts.extensions.filter { $0.package == package && $0.target == target.name }.map(\.extended)),
            peer: peer,
            needed: needed,
            taken: taken,
            beneath: beneath
        )
        let standing = Census.Part.Placement.standing(Swift.Array(grouped.values), in: placement)
        guard standing.count > 1 else { return [] }
        let declaring = Census.Reference.Declaring(package: package, target: target.name)
        let extended = Set(declared.map(\.description)).subtracting(types)
        let parts = standing.map { keys in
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
