import GitHub_API
import Package
import Package_Manager_Model
public import Tagged
import Text

extension Array where Element == Census.Body.Trial {
    public init(trial reading: Census.Run.Reading, classes: [Census.Repository.ID: Census.Repository.Class]) {
        var resolved: [Census.Package.ID: [Census.Reference.Resolved]] = [:]
        for reference in reading.resolved { resolved[reference.package, default: []].append(reference) }
        let dependencies = Self.dependencies(of: reading.revisions)
        var closures: [Census.Package.ID: Set<Census.Package.ID>] = [:]
        for package in dependencies.keys { closures[package] = Self.closure(of: package, in: dependencies) }
        var modules: Set<String> = ["Swift", "Synchronization", "_Concurrency", "Testing", "Builtin", "Observation", "RegexBuilder"]
        for facts in reading.revisions {
            for target in facts.targets { modules.insert(Self.module(target.name.underlying)) }
        }

        var found: [Census.Body.Trial] = []
        for facts in reading.revisions {
            let repository = facts.revision.repository.id
            guard let stated = classes[repository], Census.Repository.Class.libraries.contains(stated) else { continue }
            let declared = Set(facts.declarations.map(\.path.description))
            let read = facts.packages.flatMap { resolved[$0.id] ?? [] }
            var targets: [Census.Revision.Exposed: Census.Target] = [:]
            for target in facts.targets { targets[.init(package: target.package, target: target.name)] = target }
            var imports: [Census.Revision.Exposed: Set<String>] = [:]
            for imported in facts.imports {
                let module = String(imported.module.prefix { $0 != "." })
                guard !modules.contains(module) else { continue }
                imports[.init(package: imported.package, target: imported.target), default: []].insert(module)
            }
            for (body, member, named) in [Census.Body].found(general: facts, resolved: read) {
                let exposed = Census.Revision.Exposed(package: body.package, target: body.target)
                let target = targets[exposed]
                let outside = (imports[exposed] ?? []).sorted()
                var kinds: Set<Census.Body.Trial.Kind> = []
                if named.isEmpty { kinds.insert(outside.isEmpty ? .standardLibraryOnly : .outsideFleetOnly) }
                if target?.kind == .macro { kinds.insert(.macroTarget) }
                if body.target.underlying.hasSuffix("Test Support") { kinds.insert(.testSupport) }
                if !member.condition.isEmpty || !(target?.gates.isEmpty ?? true) { kinds.insert(.conditioned) }
                if member.isInExtension, !Self.holds(member.owner, in: declared), named.count > 1 { kinds.insert(.joining) }
                found.append(
                    .init(
                        repository: repository,
                        class: stated,
                        package: body.package,
                        target: body.target,
                        owner: body.owner,
                        member: body.member,
                        file: member.file,
                        line: member.line.underlying,
                        named: named.sorted { $0.underlying < $1.underlying },
                        lowest: Self.lowest(taking: named, in: closures),
                        outside: outside,
                        kinds: kinds
                    )
                )
            }
        }
        self = found
    }
}

extension Array where Element == Census.Body.Trial {
    static func holds(_ path: Census.Declaration.Path, in declared: Set<String>) -> Bool {
        [Census.Body].isDeclared(path, in: declared)
    }

    static func module(_ target: String) -> String {
        String(target.map { $0.isLetter || $0.isNumber || $0 == "_" ? $0 : "_" })
    }

    static func dependencies(of revisions: [Census.Revision.Facts]) -> [Census.Package.ID: Set<Census.Package.ID>] {
        var roots: [String: Census.Package.ID] = [:]
        for facts in revisions {
            let repository = facts.revision.repository
            for package in facts.packages where package.id.underlying == repository.id.underlying {
                roots[(repository.origin?.description ?? repository.id.underlying).lowercased()] = package.id
            }
        }
        var dependencies: [Census.Package.ID: Set<Census.Package.ID>] = [:]
        for facts in revisions {
            for package in facts.packages { dependencies[package.id] = [] }
            for dependency in facts.dependencies {
                var location = dependency.location.lowercased()
                if location.hasSuffix(".git") { location.removeLast(4) }
                let slug = location.split(separator: "/").suffix(2).joined(separator: "/")
                guard let taken = roots[slug], taken != dependency.package else { continue }
                dependencies[dependency.package, default: []].insert(taken)
            }
        }
        return dependencies
    }

    static func closure(
        of package: Census.Package.ID,
        in dependencies: [Census.Package.ID: Set<Census.Package.ID>]
    ) -> Set<Census.Package.ID> {
        var seen: Set<Census.Package.ID> = [package]
        var pending = [package]
        while let next = pending.popLast() {
            for taken in dependencies[next] ?? [] where seen.insert(taken).inserted { pending.append(taken) }
        }
        return seen
    }

    static func lowest(
        taking named: Set<Census.Package.ID>,
        in closures: [Census.Package.ID: Set<Census.Package.ID>]
    ) -> Census.Package.ID? {
        guard !named.isEmpty else { return nil }
        return closures.filter { named.isSubset(of: $0.value) }
            .min { ($0.value.count, $0.key.underlying) < ($1.value.count, $1.key.underlying) }?
            .key
    }
}
