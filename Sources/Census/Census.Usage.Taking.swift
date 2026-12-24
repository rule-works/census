import Package
import Tagged

extension Census.Usage {
    struct Taking {
        let traits: Census.Traits
        private(set) var products: [Census.Package.ID: [String: Census.Product]] = [:]
        private(set) var dependencies: [Census.Repository.ID: [Census.Traits.Located]] = [:]
        private(set) var requirements: [Census.Package.ID: [Census.Requirement]] = [:]
        private(set) var exported: [Census.Package.ID: Set<String>] = [:]

        init(_ traits: Census.Traits) {
            self.traits = traits
            for product in traits.products { products[product.package, default: [:]][product.name.underlying] = product }
            for located in traits.dependencies { dependencies[Self.repository(of: located.dependency.package), default: []].append(located) }
            for requirement in traits.requirements where requirement.kind == .product { requirements[requirement.package, default: []].append(requirement) }
            for export in traits.exports where export.isExported { exported[export.package, default: []].insert(export.module) }
        }
    }
}

extension Census.Usage.Taking {
    static func repository(of package: Census.Package.ID) -> Census.Repository.ID {
        .init(package.underlying.split(separator: "/").prefix(2).joined(separator: "/"))
    }

    func edges() -> [(source: Census.Revision.Exposed, target: Census.Revision.Exposed)] {
        var edges: [(source: Census.Revision.Exposed, target: Census.Revision.Exposed)] = []
        for requirement in traits.requirements where requirement.kind == .target {
            let source = Census.Revision.Exposed(package: requirement.package, target: requirement.target)
            edges.append((source, .init(package: requirement.package, target: .init(requirement.name))))
        }
        for located in traits.dependencies {
            let (sources, targets) = taken(by: located)
            for (source, product) in sources { for target in targets[product] ?? [] { edges.append((source, target)) } }
        }
        return edges
    }

    func taken(
        by located: Census.Traits.Located
    ) -> (sources: [(target: Census.Revision.Exposed, product: String)], targets: [String: [Census.Revision.Exposed]]) {
        guard let provider = located.from else { return ([], [:]) }
        var sources: [(target: Census.Revision.Exposed, product: String)] = []
        var targets: [String: [Census.Revision.Exposed]] = [:]
        for requirement in requirements[located.dependency.package] ?? [] {
            if let named = requirement.provider, named.underlying.lowercased() != located.dependency.identity.underlying { continue }
            guard let product = products[provider]?[requirement.name] else { continue }
            sources.append((.init(package: requirement.package, target: requirement.target), requirement.name))
            targets[requirement.name] = product.targets.map { .init(package: provider, target: $0) }
        }
        return (sources, targets)
    }

    func unread(among repositories: [Census.Usage.Repository]) -> Set<Census.Repository.ID> {
        var names: Set<String> = []
        for repository in repositories where !repository.isRead {
            guard let taken = dependencies[repository.id] else { return Set(repositories.map(\.id)) }
            names.formUnion(taken.map(\.dependency.identity.underlying))
        }
        return Set(
            repositories.filter { repository in
                !repository.isRead || names.contains(repository.id.underlying.split(separator: "/").last.map { $0.lowercased() } ?? "")
            }
            .map(\.id)
        )
    }
}
