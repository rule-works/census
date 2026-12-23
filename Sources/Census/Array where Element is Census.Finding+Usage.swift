import Package
import Package_Manager_Model
import Path
import Tagged
import Text

extension Census.Usage.Index {
    static let witnessed: [String: Set<String>] = [
        "AsyncSequence": ["makeAsyncIterator"], "AsyncIteratorProtocol": ["next"], "BitwiseCopyable": [], "CaseIterable": ["allCases"],
        "Codable": ["encode", "init"], "Collection": ["startIndex", "endIndex", "index", "subscript", "count", "isEmpty", "makeIterator"],
        "BidirectionalCollection": ["index"], "RandomAccessCollection": ["index", "distance"], "Comparable": [], "Copyable": [],
        "CustomDebugStringConvertible": ["debugDescription"], "CustomStringConvertible": ["description"], "Decodable": ["init"],
        "Encodable": ["encode"], "Equatable": [], "Error": ["localizedDescription"], "Escapable": [], "Hashable": ["hash", "hashValue"],
        "Identifiable": ["id"], "IteratorProtocol": ["next"], "LocalizedError": ["errorDescription", "failureReason", "recoverySuggestion"],
        "LosslessStringConvertible": ["init"], "RawRepresentable": ["rawValue", "init"], "Sendable": [], "SendableMetatype": [],
        "Sequence": ["makeIterator", "underestimatedCount"], "Strideable": ["advanced", "distance"], "ExpressibleByArrayLiteral": ["init"],
        "ExpressibleByStringLiteral": ["init"], "ExpressibleByIntegerLiteral": ["init"], "ExpressibleByDictionaryLiteral": ["init"],
    ]

    static let called: Set<String> = [
        "callAsFunction", "main", "wrappedValue", "projectedValue", "buildBlock", "buildExpression", "buildOptional", "buildEither",
        "buildArray", "buildPartialBlock", "buildFinalResult", "buildLimitedAvailability",
    ]

    static let marked: Set<String> = Set(witnessed.keys)

    static let judged: Set<Census.Repository.Class> = [.atom, .standard, .composition, .extensions, .preInstitute]

    func level(of package: Census.Package.ID) -> Census.Finding.Move.Level {
        switch held(package)?.class {
        case .atom, .standard: .warning
        default: .error
        }
    }

    func judges(_ package: Census.Package.ID, _ target: Package::Package.Target.Name) -> Bool {
        guard let repository = held(package), repository.isRead, repository.isNamed, let held = repository.class, Self.judged.contains(held)
        else { return false }
        return kinds[.init(package: package, target: target)] == .regular && !mayBeUsedUnread(package)
    }

    func isImplicit(_ member: Census.Member) -> Bool {
        let base = Self.base(member.name)
        guard member.kind != .`init`, member.kind != .case, member.kind != .subscript, !member.isStored || member.isStatic else { return true }
        guard let first = base.first, first.isLetter || first == "_" else { return true }
        if Self.called.contains(base) || expanded[member.package]?.contains(base) == true { return true }
        let owner = member.owner.description
        if let last = member.owner.components.last, requirements[last] != nil { return true }
        for conformance in inherited[.init(package: member.package, path: owner)] ?? [] {
            if let required = requirements[conformance] {
                if required.contains(base) { return true }
            } else if let required = Self.witnessed[conformance] {
                if required.contains(base) { return true }
            } else {
                return true
            }
        }
        return false
    }

    func add(_ user: Census.Revision.Exposed, to reach: inout Reach, from package: Census.Package.ID) -> Bool {
        if user.package != package {
            reach.others.insert(user.package)
        } else if kinds[user] != .test {
            reach.isOwn = true
        }
        return reach.isOwn || reach.others.count > 1
    }

    func reach(of member: Census.Member) -> Reach {
        var reach = Reach()
        guard let seeing = dependents[.init(package: member.package, target: member.target)] else { return reach }
        for user in named[Self.base(member.name)] ?? [] where seeing.contains(user) {
            if add(user, to: &reach, from: member.package) { break }
        }
        return reach
    }

    func reach(of declaration: Census.Declaration, members: [Census.Member]) -> Reach {
        let declaring = Census.Revision.Exposed(package: declaration.package, target: declaration.target)
        let path = declaration.path.description
        let seeing = dependents[declaring] ?? []
        var reach = Reach()
        for (writers, isResolved) in [(typed[declaring]?[path] ?? [], true), (mentioned[path] ?? [], false)] {
            for writer in writers where isResolved || seeing.contains(writer.target) {
                if writer.target == declaring, writer.from == path || writer.from.hasPrefix(path + ".") { continue }
                if add(writer.target, to: &reach, from: declaration.package) { return reach }
            }
        }
        for member in members where member.kind != .`init` && member.kind != .subscript {
            for user in named[Self.base(member.name)] ?? [] where user.package != declaration.package && seeing.contains(user) {
                if add(user, to: &reach, from: declaration.package) { return reach }
            }
        }
        return reach
    }

    static func ordered(_ packages: Set<Census.Package.ID>) -> [Census.Package.ID] {
        packages.sorted { $0.underlying < $1.underlying }
    }

    mutating func findings(of rule: Census.Rule) -> [Census.Finding] {
        switch rule {
        case .forwarded: forwarded()
        case .relayed: relayed()
        case .single, .unreached: used(rule)
        default: []
        }
    }

    mutating func used(_ rule: Census.Rule) -> [Census.Finding] {
        let owned = Dictionary(grouping: usage.members) { Owner(package: $0.package, path: $0.owner.description) }
        var findings: [Census.Finding] = []
        var removed: Set<Owner> = []
        let types = usage.declarations.filter { $0.kind != .macro && $0.kind != .typealias }
            .sorted { $0.path.components.count < $1.path.components.count }
        for declaration in types where judges(declaration.package, declaration.target) {
            let path = declaration.path.description
            let enclosing = declaration.path.components.dropLast().joined(separator: ".")
            if removed.contains(.init(package: declaration.package, path: enclosing)) {
                removed.insert(.init(package: declaration.package, path: path))
                continue
            }
            let conformances = inherited[.init(package: declaration.package, path: path)] ?? []
            guard conformances.isSubset(of: Self.marked) || declaration.kind == .protocol else { continue }
            if let last = declaration.path.components.last, associated.contains(last),
                !(inherited[.init(package: declaration.package, path: enclosing)] ?? []).isEmpty
            {
                continue
            }
            let found = reach(of: declaration, members: owned[.init(package: declaration.package, path: path)] ?? [])
            let (others, own) = (Self.ordered(found.others), found.isOwn)
            guard let finding = moved(rule, declaration.package, declaration.target, path, declaration.file.string, declaration.line.underlying, others, own)
            else { continue }
            removed.insert(.init(package: declaration.package, path: path))
            findings.append(finding)
        }
        for member in usage.members where judges(member.package, member.target) && !isImplicit(member) {
            guard !removed.contains(.init(package: member.package, path: member.owner.description)), member.access != .private || rule == .unreached
            else { continue }
            let found = reach(of: member)
            let (others, own) = (Self.ordered(found.others), found.isOwn)
            let path = member.owner.components.isEmpty ? member.name : "\(member.owner).\(member.name)"
            guard let finding = moved(rule, member.package, member.target, path, member.file.string, member.line.underlying, others, own)
            else { continue }
            if rule == .single, forwarding(member) != nil { continue }
            findings.append(finding)
        }
        return Array(Set(findings))
    }

    func moved(
        _ rule: Census.Rule,
        _ package: Census.Package.ID,
        _ target: Package::Package.Target.Name,
        _ declaration: String,
        _ file: String,
        _ line: some BinaryInteger,
        _ others: [Census.Package.ID],
        _ own: Bool
    ) -> Census.Finding? {
        let subject = "\(target.underlying): \(declaration)"
        let detail: String
        let replacement: String
        switch rule {
        case .single:
            guard !own, others.count == 1, let user = others.first, isNamed(user) else { return nil }
            detail = "\(subject) is used by \(user.underlying) alone"
            replacement = user.underlying

        case .unreached:
            guard !own, others.isEmpty else { return nil }
            detail = "\(subject) is reached by no product and no other package's test"
            replacement = "delete"

        default:
            return nil
        }
        return .init(
            rule: rule,
            package: package,
            detail: detail,
            move: .init(
                declaration: declaration,
                file: file,
                line: Int(clamping: line),
                replacement: replacement,
                users: others.map(\.underlying),
                level: level(of: package)
            )
        )
    }

    mutating func forwarding(_ member: Census.Member) -> Census.Member? {
        let parts = member.passes.split(separator: "|", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[1].isEmpty else { return nil }
        let (chain, name) = (String(parts[0]), String(parts[1]))
        guard !chain.isEmpty else { return nil }
        let lower = seen(by: .init(package: member.package, target: member.target))
        let found = (membersByName[name] ?? []).filter { candidate in
            guard candidate.package != member.package, candidate.access == .public,
                lower.contains(.init(package: candidate.package, target: candidate.target))
            else { return false }
            let owner = candidate.owner.description
            return owner == chain || owner.hasSuffix("." + chain)
        }
        return found.count == 1 ? found[0] : nil
    }

    mutating func forwarded() -> [Census.Finding] {
        var findings: [Census.Finding] = []
        for member in usage.members where !member.passes.isEmpty && member.access == .public {
            guard judges(member.package, member.target), !isImplicit(member) || member.kind == .`init`, let lower = forwarding(member),
                isNamed(lower.package)
            else { continue }
            let found = reach(of: member)
            let (others, own) = (Self.ordered(found.others), found.isOwn)
            guard !own, others.count == 1, let user = others.first, isNamed(user), isRead(user) else { continue }
            let path = member.owner.components.isEmpty ? member.name : "\(member.owner).\(member.name)"
            let replacement = lower.owner.components.isEmpty ? lower.name : "\(lower.owner).\(lower.name)"
            findings.append(
                .init(
                    rule: .forwarded,
                    package: member.package,
                    detail: "\(member.target.underlying): \(path) only passes on to \(replacement); its one user \(user.underlying) calls that",
                    move: .init(
                        declaration: path,
                        file: member.file.string,
                        line: Int(clamping: member.line.underlying),
                        replacement: replacement,
                        users: [user.underlying],
                        level: .error
                    )
                )
            )
        }
        return Array(Set(findings))
    }

    mutating func relayed() -> [Census.Finding] {
        var findings: [Census.Finding] = []
        var products: [Census.Package.ID: [String: Census.Product]] = [:]
        for product in usage.traits.products { products[product.package, default: [:]][product.name.underlying] = product }
        let declared = Dictionary(grouping: usage.declarations) { Census.Revision.Exposed(package: $0.package, target: $0.target) }
        let members = Dictionary(grouping: usage.members) { Census.Revision.Exposed(package: $0.package, target: $0.target) }
        let extended = Set(
            usage.extensions.filter { !$0.conformances.isEmpty }.map { Census.Revision.Exposed(package: $0.package, target: $0.target) }
        )
        let takes = Dictionary(grouping: usage.traits.requirements.filter { $0.kind == .product }, by: \.package)
        var written: [Census.Revision.Exposed: Set<Census.Revision.Exposed>] = [:]
        for (declaring, paths) in typed {
            for writers in paths.values { for writer in writers { written[writer.target, default: []].insert(declaring) } }
        }
        var writes: [Census.Revision.Exposed: Set<String>] = [:]
        for (name, targets) in named { for target in targets { writes[target, default: []].insert(name) } }
        var exported: [Census.Package.ID: Set<String>] = [:]
        for export in usage.traits.exports where export.isExported { exported[export.package, default: []].insert(export.module) }

        for located in usage.traits.dependencies {
            let consumer = located.dependency.package
            guard let provider = located.from, held(consumer)?.isNamed == true, isRead(consumer), isRead(provider) else { continue }
            var sources: Set<Census.Revision.Exposed> = []
            var direct: Set<Census.Revision.Exposed> = []
            for requirement in takes[consumer] ?? [] {
                if let named = requirement.provider, named.underlying.lowercased() != located.dependency.identity.underlying { continue }
                guard let product = products[provider]?[requirement.name] else { continue }
                sources.insert(.init(package: consumer, target: requirement.target))
                direct.formUnion(product.targets.map { .init(package: provider, target: $0) })
            }
            guard !sources.isEmpty else { continue }
            var within: Set<Census.Revision.Exposed> = []
            var below: Set<Census.Revision.Exposed> = []
            for target in direct {
                for seen in seen(by: target) { if seen.package == provider { within.insert(seen) } else { below.insert(seen) } }
            }
            let own = within.flatMap { members[$0] ?? [] }.filter { $0.access == .public }
            let offered = Set(own.map { Self.base($0.name) })
            guard !within.contains(where: { kinds[$0] == .macro || extended.contains($0) }),
                !within.contains(where: { declared[$0, default: []].contains { $0.kind == .macro } }),
                !own.contains(where: { $0.name.first.map { !$0.isLetter && $0 != "_" } ?? false }),
                !within.contains(where: { exported[consumer]?.contains(Census.Traits.module($0.target.underlying)) == true })
            else { continue }
            var lower: Set<Census.Revision.Exposed> = []
            var uses = false
            for source in sources {
                let resolved = written[source] ?? []
                if resolved.contains(where: { $0.package == provider }) || !(writes[source] ?? []).isDisjoint(with: offered) {
                    uses = true
                    break
                }
                lower.formUnion(resolved.filter { below.contains($0) })
            }
            let paths = Set(within.flatMap { declared[$0] ?? [] }.map(\.path.description))
            let lowered = Set(below.flatMap { declared[$0] ?? [] }.map(\.path.description))
            let spelled = paths.subtracting(lowered).contains { path in
                (mentioned[path] ?? []).contains { sources.contains($0.target) }
            }
            let packages = Set(lower.map(\.package))
            guard !uses, !spelled, packages.count == 1, let replacement = packages.first, replacement != consumer, isNamed(replacement) else { continue }
            findings.append(
                .init(
                    rule: .relayed,
                    package: consumer,
                    detail: "\(provider.underlying): taken only for what \(replacement.underlying) offers",
                    move: .init(
                        declaration: "the dependency on \(provider.underlying)",
                        file: "",
                        line: 0,
                        replacement: replacement.underlying,
                        users: [consumer.underlying],
                        level: .error
                    )
                )
            )
        }
        return Array(Set(findings))
    }
}

extension Array where Element == Census.Finding {
    public init(_ rules: [Census.Rule], of usage: Census.Usage) {
        var index = Census.Usage.Index(usage)
        self = rules.flatMap { Census.Rule.ordered(index.findings(of: $0)) }
    }
}
