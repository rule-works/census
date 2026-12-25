import Package
import Tagged

extension Array where Element == Census.Finding {
    init(unconditioned traits: Census.Traits) {
        let graph = Census.Burden.Graph(traits)
        var gatesOf: [Census.Package.ID: [Package::Package.Target.Name: Swift.Set<Swift.String>]] = [:]
        for target in traits.targets { gatesOf[target.package, default: [:]][target.name] = Swift.Set(target.gates) }
        var shipped: [Census.Package.ID: Swift.Set<Package::Package.Target.Name>] = [:]
        for product in traits.products { shipped[product.package, default: []].formUnion(product.targets) }
        var takers: [Census.Package.ID: [Package::Package.Target.Name: [Census.Requirement]]] = [:]
        for requirement in traits.requirements where requirement.kind == .target {
            takers[requirement.package, default: [:]][.init(requirement.name), default: []].append(requirement)
        }
        var declared: [Census.Package.ID: [Swift.String]] = [:]
        var implied: [Census.Package.ID: Swift.Set<Swift.String>] = [:]
        for trait in traits.traits where trait.name != "default" {
            declared[trait.package, default: []].append(trait.name)
            implied[trait.package, default: []].formUnion(trait.enables.filter { $0 != trait.name })
        }

        func isGated(
            _ target: Package::Package.Target.Name,
            by trait: Swift.String,
            in package: Census.Package.ID,
            seen: Swift.Set<Package::Package.Target.Name> = []
        ) -> Bool {
            if gatesOf[package]?[target]?.contains(trait) == true { return true }
            guard !seen.contains(target), !(shipped[package] ?? []).contains(target),
                let taking = takers[package]?[target], !taking.isEmpty
            else { return false }
            return taking.allSatisfy { requirement in
                requirement.traits.contains(trait) || isGated(requirement.target, by: trait, in: package, seen: seen.union([target]))
            }
        }

        var conditioned: [Census.Package.ID: [Package::Package.Target.Name: [Swift.String: Swift.Set<Swift.String>]]] = [:]
        for imported in traits.conditioned {
            let module = Swift.String(imported.module.prefix { $0 != "." })
            conditioned[imported.package, default: [:]][imported.target, default: [:]][module, default: []].insert(imported.condition)
        }

        func isImportGated(_ requirement: Census.Requirement, from: Census.Package.ID?, by trait: Swift.String) -> Bool {
            let roots = from.flatMap { graph.products[$0]?[requirement.name] }?.map(\.underlying) ?? [requirement.name]
            let imports = conditioned[requirement.package]?[requirement.target] ?? [:]
            let conditions = Swift.Set(roots.map(Census.Traits.module)).flatMap { imports[$0] ?? [] }
            return !conditions.isEmpty && conditions.allSatisfy { Bool(condition: $0, requires: trait) }
        }

        var findings: [Census.Finding] = []
        for package in declared.keys.sorted(by: { $0.underlying < $1.underlying }) {
            let dependencies = graph.dependencies[package] ?? []
            var byIdentity: [Swift.String: [Swift.Int]] = [:]
            var byProduct: [Swift.String: [Swift.Int]] = [:]
            for (index, located) in dependencies.enumerated() {
                byIdentity[located.dependency.identity.underlying.lowercased(), default: []].append(index)
                guard let from = located.from else { continue }
                for product in (graph.products[from] ?? [:]).keys { byProduct[product, default: []].append(index) }
            }
            var takingOf: [Swift.Int: [Census.Requirement]] = [:]
            for requirement in (graph.requirements[package] ?? [:]).values.joined() where requirement.kind == .product {
                var indices = Swift.Set(byProduct[requirement.name] ?? [])
                if let provider = requirement.provider { indices.formUnion(byIdentity[provider.underlying.lowercased()] ?? []) }
                for index in indices { takingOf[index, default: []].append(requirement) }
            }
            let all = Swift.Set(declared[package] ?? [])
            for trait in all.subtracting(implied[package] ?? []).sorted() {
                var parts: [Swift.String] = []
                for (index, located) in dependencies.enumerated() {
                    let taking = takingOf[index] ?? []
                    func isBehind(_ requirement: Census.Requirement, _ trait: Swift.String) -> Bool {
                        isGated(requirement.target, by: trait, in: package) || isImportGated(requirement, from: located.from, by: trait)
                    }
                    func isTraitOnly(_ requirement: Census.Requirement) -> Bool { all.contains { isBehind(requirement, $0) } }
                    guard !taking.isEmpty, taking.allSatisfy(isTraitOnly) else { continue }
                    func isOpen(_ requirement: Census.Requirement) -> Bool {
                        isBehind(requirement, trait) && !requirement.traits.contains { isBehind(requirement, $0) }
                    }
                    let open = Swift.Set(taking.filter(isOpen).map(\.target.underlying))
                    guard !open.isEmpty else { continue }
                    parts.append("\(Census.Burden.Graph.name(located)) for \(open.sorted().joined(separator: ", "))")
                }
                guard !parts.isEmpty else { continue }
                findings.append(
                    .init(rule: .unconditionedTraitDependency, package: package, detail: "\(trait): \(Swift.Set(parts).sorted().joined(separator: "; "))")
                )
            }
        }
        self = findings
    }
}
