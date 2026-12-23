import Package
import Package_Manager_Model
import Tagged

extension Census.Usage {
    struct Index {
        let usage: Census.Usage
        var repositories: [Census.Repository.ID: Census.Usage.Repository] = [:]
        var kinds: [Census.Revision.Exposed: Package::Package.Manifest.Target.Kind] = [:]
        var edges: [Census.Revision.Exposed: Set<Census.Revision.Exposed>] = [:]
        var reached: [Census.Revision.Exposed: Set<Census.Revision.Exposed>] = [:]
        var named: [String: Set<Census.Revision.Exposed>] = [:]
        var typed: [Census.Revision.Exposed: [String: Set<Census.Usage.Index.Writer>]] = [:]
        var mentioned: [String: Set<Census.Usage.Index.Writer>] = [:]
        var expanded: [Census.Package.ID: Set<String>] = [:]
        var requirements: [String: Set<String>] = [:]
        var inherited: [Census.Usage.Index.Owner: Set<String>] = [:]
        var dependents: [Census.Revision.Exposed: Set<Census.Revision.Exposed>] = [:]
        var membersByName: [String: [Census.Member]] = [:]
        var associated: Set<String> = ["Element", "Iterator", "Index", "SubSequence", "Indices", "ID", "RawValue", "Body", "Failure", "AsyncIterator"]
        var takenUnread: Set<String> = []
        var isAnyUnreadUnknown = false

        init(_ usage: Census.Usage) {
            self.usage = usage
            for repository in usage.repositories { repositories[repository.id] = repository }
            for target in usage.targets { kinds[.init(package: target.package, target: target.name)] = target.kind }
            connect()
            invert()
            record()
            conform()
        }
    }
}

extension Census.Usage.Index {

    static func repository(of package: Census.Package.ID) -> Census.Repository.ID {
        .init(package.underlying.split(separator: "/").prefix(2).joined(separator: "/"))
    }

    static func base(_ name: String) -> String { String(name.prefix { $0 != "(" }) }

    static func bare(_ type: String) -> String {
        let plain = type.prefix { $0 != "<" }.drop { $0 == "@" }
        return String(plain.split(separator: " ").last?.split(separator: ".").last ?? "")
    }

    func held(_ package: Census.Package.ID) -> Census.Usage.Repository? { repositories[Self.repository(of: package)] }

    func isNamed(_ package: Census.Package.ID) -> Bool { held(package)?.isNamed ?? false }

    func isRead(_ package: Census.Package.ID) -> Bool { held(package)?.isRead ?? false }

    mutating func connect() {
        var products: [Census.Package.ID: [String: Census.Product]] = [:]
        for product in usage.traits.products { products[product.package, default: [:]][product.name.underlying] = product }
        var located: [Census.Package.ID: [Census.Traits.Located]] = [:]
        for dependency in usage.traits.dependencies { located[dependency.dependency.package, default: []].append(dependency) }
        for requirement in usage.traits.requirements {
            let source = Census.Revision.Exposed(package: requirement.package, target: requirement.target)
            switch requirement.kind {
            case .target:
                edges[source, default: []].insert(.init(package: requirement.package, target: .init(requirement.name)))

            case .product:
                for dependency in located[requirement.package] ?? [] {
                    guard let from = dependency.from, let product = products[from]?[requirement.name] else { continue }
                    if let provider = requirement.provider, provider.underlying.lowercased() != dependency.dependency.identity.underlying {
                        continue
                    }
                    for target in product.targets { edges[source, default: []].insert(.init(package: from, target: target)) }
                }
            }
        }
    }

    mutating func seen(by target: Census.Revision.Exposed) -> Set<Census.Revision.Exposed> {
        if let known = reached[target] { return known }
        var found: Set<Census.Revision.Exposed> = []
        var pending = [target]
        while let next = pending.popLast() {
            guard found.insert(next).inserted else { continue }
            pending += edges[next] ?? []
        }
        reached[target] = found
        return found
    }

    mutating func record() {
        for use in usage.uses {
            let target = Census.Revision.Exposed(package: use.package, target: use.target)
            if kinds[target] == .macro { expanded[use.package, default: []].insert(Self.base(use.name)) }
            named[Self.base(use.name), default: []].insert(target)
        }
        for call in usage.calls {
            named[Self.base(call.name), default: []].insert(.init(package: call.package, target: call.target))
        }
        for reference in usage.references {
            let declaring = Census.Revision.Exposed(package: reference.declaring.package, target: reference.declaring.target)
            let writer = Writer(target: .init(package: reference.package, target: reference.target), from: reference.from.description)
            var components = reference.type.components
            while !components.isEmpty {
                typed[declaring, default: [:]][components.joined(separator: "."), default: []].insert(writer)
                components.removeLast()
            }
        }
        for reference in usage.written {
            let writer = Writer(target: .init(package: reference.package, target: reference.target), from: reference.from.description)
            var components = reference.written.chain.components
            while !components.isEmpty {
                mentioned[components.joined(separator: "."), default: []].insert(writer)
                components.removeLast()
            }
        }
        var taken: [Census.Repository.ID: Set<String>] = [:]
        for located in usage.traits.dependencies {
            taken[Self.repository(of: located.dependency.package), default: []].insert(located.dependency.identity.underlying)
        }
        for repository in usage.repositories where !repository.isRead {
            if let names = taken[repository.id] {
                takenUnread.formUnion(names)
            } else {
                isAnyUnreadUnknown = true
            }
        }
    }

    mutating func invert() {
        var targets = Set(kinds.keys)
        targets.formUnion(edges.keys)
        for target in targets {
            for seen in seen(by: target) { dependents[seen, default: []].insert(target) }
        }
    }

    func mayBeUsedUnread(_ package: Census.Package.ID) -> Bool {
        if !isRead(package) || isAnyUnreadUnknown { return true }
        let name = Self.repository(of: package).underlying.split(separator: "/").last.map { $0.lowercased() } ?? ""
        return takenUnread.contains(name)
    }

    mutating func conform() {
        let protocols = Set(usage.declarations.filter { $0.kind == .protocol }.map { $0.path.components.last ?? "" })
        for member in usage.members {
            membersByName[member.name, default: []].append(member)
            guard let owner = member.owner.components.last, protocols.contains(owner) else { continue }
            requirements[owner, default: []].insert(Self.base(member.name))
        }
        for declaration in usage.declarations { associated.formUnion(declaration.associated) }
        for declaration in usage.declarations {
            inherited[.init(package: declaration.package, path: declaration.path.description), default: []]
                .formUnion(declaration.inherits.map(Self.bare))
        }
        for extended in usage.extensions {
            inherited[.init(package: extended.package, path: extended.extended.description), default: []]
                .formUnion(extended.conformances.map(Self.bare))
        }
    }
}
