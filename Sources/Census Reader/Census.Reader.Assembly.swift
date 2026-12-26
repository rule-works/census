#if Reader
    internal import Cardinal
    internal import Census
    internal import GitHub_API
    internal import Package
    internal import Package_Graph_Syntax
    internal import Package_Manager
    internal import Package_Manager_Model
    internal import Path
    internal import Tagged
    internal import Time

    extension Census.Reader {
        struct Assembly {
            var root: Swift.String
            var revisions: [Census.Revision.Facts]
            var manifests: [Manifest]
            var sources: [Sources]
            var files: [(Swift.Int, Swift.String, Facts?)]
            var failures: [(package: Census.Package.ID, reason: Swift.String)]
        }
    }

    extension Census.Reader.Assembly {
        func reading(
            name: Swift.String,
            at: Time.Instant
        ) throws(Census.Reader.Error) -> (Census.Run.Reading, Census.Reader.Summary) {
            try Self.reading(self, name: name, at: at)
        }

        func package(_ index: Swift.Int) -> Census.Package.ID {
            Self.package(self, index)
        }

        static func reading(
            _ assembly: Self,
            name: Swift.String,
            at: Time.Instant
        ) throws(Census.Reader.Error) -> (Census.Run.Reading, Census.Reader.Summary) {
            let (revisions, manifests, sources) = (assembly.revisions, assembly.manifests, assembly.sources)
            let (files, failures) = (assembly.files, assembly.failures)
            var summary = Census.Reader.Summary()
            summary.repositories = revisions.count
            summary.packages = manifests.count
            summary.targets = sources.count
            summary.files = files.count
            summary.failures = failures.count

            var facts = revisions
            var repositories: [Census.Repository.ID: Swift.Int] = [:]
            for (offset, revision) in revisions.enumerated() { repositories[revision.revision.repository.id] = offset }
            var homes: [Swift.Int] = []
            for manifest in manifests {
                guard let home = repositories[manifest.repository] else { throw .unversioned(manifest.id.underlying) }
                homes.append(home)
            }
            func home(_ index: Swift.Int) -> Swift.Int { homes[sources[index].package] }

            for (manifest, home) in zip(manifests, homes) {
                facts[home].packages.append(Self.package(manifest))
                facts[home].dependencies += Self.dependencies(manifest)
                facts[home].traits += Self.traits(manifest)
                facts[home].products += Self.products(manifest)
            }
            let graph = Graph(
                manifests: manifests,
                sources: sources,
                targetIndex: Self.targetIndex(manifests: manifests, sources: sources),
                dependencyPackages: assembly.dependencyPackages()
            )
            var counts = [(files: Swift.Int, lines: Swift.Int)](repeating: (0, 0), count: sources.count)
            var gates = [[Package.Trait.Gate]](repeating: [], count: sources.count)
            var conditions = [Swift.Set<Swift.String>](repeating: [], count: sources.count)
            for (target, _, read) in files {
                counts[target].files += 1
                counts[target].lines += read?.lines ?? 0
                gates[target].append(read?.gate ?? .open)
                conditions[target].formUnion(read?.conditions ?? [])
            }
            let declared = manifests.map { Swift.Set($0.evaluation.traits.map(\.name)) }
            for (index, target) in sources.enumerated() {
                facts[home(index)].targets.append(
                    .init(
                        package: assembly.package(index),
                        name: target.manifest.name,
                        kind: target.manifest.kind,
                        path: target.path,
                        files: Cardinal(Swift.UInt(counts[index].files)),
                        lines: Cardinal(Swift.UInt(counts[index].lines)),
                        gates: Package.Trait.Gate.traits(of: gates[index], declared: declared[target.package]).sorted(),
                        reads: conditions[index].union(target.manifest.settings.flatMap { $0.traits ?? [] })
                            .intersection(declared[target.package]).sorted()
                    )
                )
                facts[home(index)].requirements += assembly.dependencies(of: index, in: graph)
            }

            var imports = [[Census.Import: Swift.Int]](repeating: [:], count: sources.count)
            var uses = [[Swift.String: Cardinal]](repeating: [:], count: sources.count)
            var references = [[Census.Reference: Swift.Int]](repeating: [:], count: sources.count)
            for (target, _, read) in files {
                guard let read else { continue }
                for imported in Swift.Set(read.imports) { imports[target][imported, default: 0] += 1 }
                for use in read.uses { uses[target][use.name, default: 0] += use.count }
                if sources[target].manifest.kind == .macro {
                    for word in read.quoted { uses[target][word, default: 0] += 1 }
                }
                for reference in read.references { references[target][reference, default: 0] += 1 }
                facts[home(target)].extensions += read.extensions
            }
            for index in sources.indices {
                facts[home(index)].imports += imports[index].sorted { Self.precedes($0.key, $1.key) }.map { imported, count in
                    var imported = imported
                    imported.files = Cardinal(Swift.UInt(count))
                    return imported
                }
                facts[home(index)].uses += uses[index].sorted { $0.key < $1.key }.map { name, count in
                    .init(package: assembly.package(index), target: sources[index].manifest.name, name: name, count: count)
                }
            }

            let ordered = files.sorted { left, right in
                (manifests[sources[left.0].package].id.underlying, sources[left.0].name, left.1)
                    < (manifests[sources[right.0].package].id.underlying, sources[right.0].name, right.1)
            }
            var declarations: [(path: Census.Declaration.Path, target: Swift.Int)] = []
            for (target, _, read) in ordered {
                guard let read else { continue }
                declarations += read.declarations.map { ($0.path, target) }
                facts[home(target)].declarations += read.declarations
                facts[home(target)].members += read.members
                facts[home(target)].locks += read.locks
                facts[home(target)].passages += read.passages
                facts[home(target)].mentions += read.mentions
                summary.types += read.declarations.count
                summary.members += read.members.count
            }

            var named = [Swift.Set<Swift.String>](repeating: [], count: sources.count)
            var calls = [[Census.Member.Call: Swift.Int]](repeating: [:], count: sources.count)
            for (target, _, read) in ordered {
                guard let read else { continue }
                named[target].formUnion(read.members.map(\.name))
            }
            for (target, _, read) in ordered {
                guard let read else { continue }
                for call in read.calls where named[target].contains(call.name) { calls[target][call, default: 0] += 1 }
            }
            for (target, call) in Self.naming(ordered) { calls[target][call, default: 0] += 1 }
            var passed = [Swift.Set<Swift.String>](repeating: [], count: sources.count)
            var functions = [Swift.Set<Swift.String>](repeating: [], count: sources.count)
            for (target, _, read) in ordered {
                guard let read else { continue }
                passed[target].formUnion(read.bare)
                for member in read.members where member.kind == .func {
                    functions[target].insert(Swift.String(member.name.prefix { $0 != "(" }))
                }
            }
            for index in sources.indices {
                let held = Swift.Set(facts[home(index)].uses.filter { $0.target == sources[index].manifest.name }.map(\.name))
                facts[home(index)].uses += passed[index].intersection(functions[index]).subtracting(held).sorted().map { name in
                    .init(package: assembly.package(index), target: sources[index].manifest.name, name: name, count: 1)
                }
            }
            for index in sources.indices {
                facts[home(index)].calls += calls[index].sorted { Self.precedes($0.key, $1.key) }.map { call, count in
                    var call = call
                    call.count = Cardinal(Swift.UInt(count))
                    return call
                }
            }

            var written: [(target: Swift.Int, reference: Census.Reference)] = []
            for index in sources.indices {
                for (reference, count) in references[index].sorted(by: { Self.precedes($0.key, $1.key) }) {
                    var reference = reference
                    reference.count = Cardinal(Swift.UInt(count))
                    summary.references += count
                    written.append((index, reference))
                    facts[home(index)].references.append(reference)
                }
            }
            let resolution = Resolution(assembly: assembly, graph: graph, declarations: declarations).links(of: written)
            summary.resolved = resolution.resolved.count
            summary.ambiguous = resolution.resolved.filter(\.isAmbiguous).count
            summary.unresolved = resolution.unresolved.count

            for failure in failures {
                let enclosing = Census.Reader.enclosing(failure.package, in: revisions.map(\.revision.repository.id))
                guard let home = repositories[enclosing] else { throw .unversioned(failure.package.underlying) }
                facts[home].failures.append(.init(package: failure.package, reason: failure.reason))
            }
            return (
                .init(
                    judging: .init(name: name, at: at, revisions: facts, resolved: resolution.resolved, unresolved: resolution.unresolved),
                    written: Self.written(assembly, facts.flatMap(\.requirements))
                ),
                summary
            )
        }

        static func naming(_ files: [(Swift.Int, Swift.String, Census.Reader.Facts?)]) -> [(Swift.Int, Census.Member.Call)] {
            var functions: [Swift.Int: [Swift.String: Swift.Set<Swift.String>]] = [:]
            for (target, _, read) in files {
                for member in read?.members ?? [] where member.kind == .func && member.owner.components.isEmpty {
                    functions[target, default: [:]][Swift.String(member.name.prefix { $0 != "(" }), default: []].insert(member.name)
                }
            }
            var found: [(Swift.Int, Census.Member.Call)] = []
            for (target, _, read) in files {
                for value in read?.values ?? [] {
                    for name in (functions[target]?[value.name] ?? []).sorted() {
                        found.append(
                            (
                                target,
                                .init(
                                    package: value.package,
                                    target: value.target,
                                    from: value.from,
                                    member: value.member,
                                    name: name,
                                    file: value.file
                                )
                            )
                        )
                    }
                }
            }
            return found
        }

        static func written(_ assembly: Self, _ requirements: [Census.Requirement]) -> Swift.Set<Census.Parts.Written> {
            var reached: [Census.Package.ID: Swift.Set<Package::Package.Target.Name>] = [:]
            var pending: [(Census.Package.ID, Package::Package.Target.Name)] = assembly.sources.indices
                .filter { assembly.sources[$0].manifest.kind == .macro }
                .map { (assembly.package($0), assembly.sources[$0].manifest.name) }
            var needed: [Census.Package.ID: [Package::Package.Target.Name: [Package::Package.Target.Name]]] = [:]
            for requirement in requirements where requirement.kind == .target {
                needed[requirement.package, default: [:]][requirement.target, default: []].append(.init(requirement.name))
            }
            while let (package, target) = pending.popLast() {
                guard reached[package, default: []].insert(target).inserted else { continue }
                pending += (needed[package]?[target] ?? []).map { (package, $0) }
            }
            var modules: [Census.Package.ID: [Swift.String: Package::Package.Target.Name]] = [:]
            for (index, source) in assembly.sources.enumerated() where source.manifest.kind == .regular {
                let name = source.manifest.name
                let module = Swift.String(name.underlying.map { $0.isLetter || $0.isNumber ? $0 : "_" })
                modules[assembly.package(index), default: [:]][module] = name
            }
            var written: Swift.Set<Census.Parts.Written> = []
            for (index, file, read) in assembly.files {
                let package = assembly.package(index)
                guard reached[package]?.contains(assembly.sources[index].manifest.name) == true else { continue }
                for qualified in read?.qualified ?? [] {
                    guard let target = modules[package]?[qualified.module] else { continue }
                    let writer = qualified.from.isEmpty ? [file] : qualified.from
                    let expansion = Census.Declaration.Path([assembly.sources[index].manifest.name.underlying] + writer)
                    written.insert(.init(package: package, target: target, name: qualified.name, expansion: expansion))
                }
            }
            return written
        }

        static func package(_ assembly: Self, _ index: Swift.Int) -> Census.Package.ID {
            assembly.manifests[assembly.sources[index].package].id
        }
    }

    extension Census.Reader.Assembly {
        static func package(_ manifest: Census.Reader.Manifest) -> Census.Package {
            .init(
                id: manifest.id,
                name: manifest.evaluation.name,
                isNested: manifest.id.underlying != manifest.repository.underlying,
                tools: manifest.evaluation.toolsVersion
            )
        }

        static func dependencies(_ manifest: Census.Reader.Manifest) -> [Census.Dependency] {
            manifest.evaluation.dependencies.map { dependency in
                .init(
                    package: manifest.id,
                    identity: dependency.identity,
                    kind: Self.kind(dependency.source),
                    location: Self.location(dependency.source),
                    requirement: Self.requirement(dependency.requirement),
                    traits: dependency.traits.map(\.name),
                    conditions: Swift.Set(dependency.traits.flatMap { $0.condition?.traits ?? [] }).sorted()
                )
            }
        }

        static func traits(_ manifest: Census.Reader.Manifest) -> [Census.Trait] {
            manifest.evaluation.traits.map { .init(package: manifest.id, name: $0.name, enables: $0.enabledTraits) }
        }

        static func products(_ manifest: Census.Reader.Manifest) -> [Census.Product] {
            manifest.evaluation.products.map {
                .init(package: manifest.id, name: $0.name, kind: $0.kind, targets: $0.targets)
            }
        }

        func dependencies(of index: Swift.Int, in graph: Graph) -> [Census.Requirement] {
            Self.dependencies(self, of: index, in: graph)
        }

        static func dependencies(_ assembly: Self, of index: Swift.Int, in graph: Graph) -> [Census.Requirement] {
            let target = assembly.sources[index]
            return target.manifest.dependencies.map { dependency in
                let condition = target.manifest.conditions[dependency]
                let kind: Census.Requirement.Kind
                let name: Swift.String
                let from: Package::Package.Name?
                switch dependency {
                case .target(let named):
                    kind = .target
                    name = named.underlying
                    from = nil

                case .product(let named, let package):
                    kind = .product
                    name = named.underlying
                    from = package

                case .byName(let named):
                    kind = graph.sameTarget(named, package: target.package) == nil ? .product : .target
                    name = named
                    from = nil
                }
                return .init(
                    package: assembly.package(index),
                    target: target.manifest.name,
                    kind: kind,
                    name: name,
                    provider: from,
                    platforms: condition?.platforms ?? [],
                    traits: condition?.traits.map { $0.sorted() } ?? []
                )
            }
        }

        static func precedes(_ lhs: Census.Import, _ rhs: Census.Import) -> Swift.Bool {
            let left = (lhs.module, lhs.access?.rawValue ?? "", lhs.attributes.joined(separator: ","), lhs.condition, lhs.isExported ? 1 : 0)
            let right = (rhs.module, rhs.access?.rawValue ?? "", rhs.attributes.joined(separator: ","), rhs.condition, rhs.isExported ? 1 : 0)
            return left < right
        }

        static func precedes(_ lhs: Census.Member.Call, _ rhs: Census.Member.Call) -> Swift.Bool {
            let left = (lhs.file.string, lhs.from.description, lhs.member, lhs.name, lhs.type)
            return left < (rhs.file.string, rhs.from.description, rhs.member, rhs.name, rhs.type)
        }

        static func precedes(_ lhs: Census.Reference, _ rhs: Census.Reference) -> Swift.Bool {
            let left = (lhs.from.description, lhs.member, lhs.written.description, lhs.position, lhs.isGeneric ? 1 : 0)
            let right = (rhs.from.description, rhs.member, rhs.written.description, rhs.position, rhs.isGeneric ? 1 : 0)
            if left != right { return left < right }
            if lhs.from != rhs.from { return lhs.from.components.lexicographicallyPrecedes(rhs.from.components) }
            return lhs.written.chain.components.lexicographicallyPrecedes(rhs.written.chain.components)
        }
    }

    extension Census.Reader.Assembly {
        static func targetIndex(
            manifests: [Census.Reader.Manifest],
            sources: [Census.Reader.Sources]
        ) -> [[Swift.String: Swift.Int]] {
            var index = [[Swift.String: Swift.Int]](repeating: [:], count: manifests.count)
            for (offset, target) in sources.enumerated() where index[target.package][target.name] == nil {
                index[target.package][target.name] = offset
            }
            return index
        }

        func dependencyPackages() -> [[Swift.String: Swift.Int]] {
            Self.dependencyPackages(self)
        }

        static func dependencyPackages(_ assembly: Self) -> [[Swift.String: Swift.Int]] {
            let (manifests, revisions, root) = (assembly.manifests, assembly.revisions, assembly.root)
            var byPath: [Census.Package.ID: Swift.Int] = [:]
            for (offset, manifest) in manifests.enumerated() { byPath[manifest.id] = offset }
            var byOrigin: [Swift.String: [Swift.String]] = [:]
            for revision in revisions.map(\.revision) {
                guard let origin = revision.repository.origin else { continue }
                byOrigin[origin.description.lowercased(), default: []].append(revision.repository.id.underlying)
            }
            func canonical(_ slug: GitHub.API.Repository.Slug) -> Swift.Int? {
                let lowered = slug.description.lowercased()
                let candidates = (byOrigin[lowered] ?? []).filter { byPath[.init($0)] != nil }
                let preferred =
                    candidates.first { $0.lowercased() == lowered || $0.lowercased().hasSuffix("/" + lowered) }
                    ?? candidates.min { ($0.count, $0) < ($1.count, $1) }
                return preferred.flatMap { byPath[.init($0)] }
            }
            return manifests.map { manifest in
                var result: [Swift.String: Swift.Int] = [:]
                let directory = Census.Reader.file(Census.Reader.absolute(manifest.id.underlying, root: root))
                func package(at location: Swift.String) -> Swift.Int? {
                    guard let directory, let written = Census.Reader.file(location), let root = Census.Reader.file(root) else { return nil }
                    return Self.relative(Self.normalize(written, in: directory), root: root).flatMap { byPath[$0] }
                }
                for dependency in manifest.evaluation.dependencies {
                    let found: Swift.Int?
                    switch dependency.source {
                    case .fileSystem(_, let path):
                        found = package(at: path)

                    case .sourceControl(_, .local(let path), _):
                        found = package(at: path)

                    case .sourceControl(_, .remote(let uri), _):
                        found = GitHub.API.Repository.Slug(remote: "\(uri)").flatMap(canonical)

                    case .registry:
                        found = nil
                    }
                    if let found { result[dependency.identity.underlying.lowercased()] = found }
                }
                return result
            }
        }

        static func normalize(_ path: Path::Path, in directory: Path::Path) -> Path::Path? {
            let joined = path.string.hasPrefix("/") ? path.string : directory.string + "/" + path.string
            var components: [Swift.Substring] = []
            for component in joined.split(separator: "/") {
                switch component {
                case ".": continue
                case "..": if !components.isEmpty { components.removeLast() }
                default: components.append(component)
                }
            }
            return Census.Reader.file("/" + components.joined(separator: "/"))
        }

        static func relative(_ path: Path::Path?, root: Path::Path) -> Census.Package.ID? {
            guard let path else { return nil }
            let (text, root) = (path.string, root.string)
            if text == root { return "." }
            guard text.hasPrefix(root + "/") else { return nil }
            return .init(Swift.String(text.dropFirst(root.count + 1)))
        }

        static func moduleName(_ target: Swift.String) -> Swift.String {
            var name = Swift.String(
                target.map { $0.isLetter || $0.isNumber || $0 == "_" ? $0 : "_" }
            )
            if name.first?.isNumber == true { name = "_" + name }
            return name
        }

        static func kind(_ source: Package.Dependency.Evaluation.Source) -> Census.Dependency.Kind {
            switch source {
            case .fileSystem: .path
            case .sourceControl(_, .local, _): .local
            case .sourceControl: .url
            case .registry: .registry
            }
        }

        static func location(_ source: Package.Dependency.Evaluation.Source) -> Swift.String {
            switch source {
            case .fileSystem(_, let path): path
            case .sourceControl(_, .local(let path), _): path
            case .sourceControl(_, .remote(let uri), _): "\(uri)"
            case .registry(let identity, _): "\(identity)"
            }
        }

        static func requirement(_ requirement: Package.Requirement?) -> Swift.String {
            guard let requirement else { return "" }
            switch requirement {
            case .from(let version): return "from \(version)"
            case .upToNextMajor(let version): return "upToNextMajor \(version)"
            case .upToNextMinor(let version): return "upToNextMinor \(version)"
            case .range(let range): return "range \(range)"
            case .exact(let version): return "exact \(version)"
            case .branch(let branch): return "branch \(branch)"
            case .revision(let revision): return "revision \(revision)"
            }
        }
    }
#endif
