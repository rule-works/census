import Git
import Package
import Package_Manager_Model
import Tagged

extension Census.Usage {
    struct Judge {
        let turn: Turn
        let taking: Taking
        let digests: [Census.Repository.ID: Digest]
        let symbols: Symbols
        let witnessed: [Symbol: Set<Symbol>]
        let named: Postings<Int>
        let typed: Postings<Pair>
        let mentioned: Postings<Mention>
        let passed: Postings<Candidate>
        private var offers: [Unit: Offer] = [:]
    }
}

extension Census.Usage.Judge {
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

    static let classes: Set<Census.Repository.Class> = [.atom, .standard, .composition, .extensions, .preInstitute]

    init(
        _ turn: Census.Usage.Turn,
        taking: Census.Usage.Taking,
        over digests: [Census.Repository.ID: Census.Usage.Digest],
        in symbols: Census.Usage.Symbols,
        judging judged: Set<Census.Repository.ID>
    ) {
        self.turn = turn
        self.taking = taking
        self.digests = digests
        self.symbols = symbols
        var witnessed: [Census.Usage.Symbol: Set<Census.Usage.Symbol>] = [:]
        for (type, names) in Self.witnessed {
            if let type = symbols.find(type) { witnessed[type] = Set(names.compactMap { symbols.find($0) }) }
        }
        self.witnessed = witnessed

        let places = symbols.places
        var isNamed = [Bool](repeating: false, count: places)
        var isDeclared = isNamed
        var isPassed = isNamed
        for id in judged {
            guard let digest = digests[id] else { continue }
            for member in digest.members {
                isNamed[Int(member.base.number)] = true
                if let passed = member.passed { isPassed[Int(passed.number)] = true }
            }
            for declaration in digest.declarations { isDeclared[Int(declaration.path.number)] = true }
        }
        let numbers = digests.mapValues { digest in digest.units.map { turn.graph.place(of: $0) } }
        named = .init(places: places, empty: 0) { give in
            for (id, digest) in digests {
                let users = numbers[id] ?? []
                for name in digest.names where isNamed[Int(name.base.number)] {
                    if let user = users[Int(name.unit)] { give(name.base, user) }
                }
            }
        }
        let unit = Census.Usage.Unit(package: .init(number: 0), target: .init(number: 0))
        typed = .init(places: places, empty: .init(declaring: unit, user: unit)) { give in
            for digest in digests.values {
                for typed in digest.typed where isDeclared[Int(typed.path.number)] {
                    give(typed.path, .init(declaring: typed.declaring, user: digest.units[Int(typed.unit)]))
                }
            }
        }
        mentioned = .init(places: places, empty: .init(user: 0, isOutside: false)) { give in
            for (id, digest) in digests {
                let users = numbers[id] ?? []
                for mention in digest.mentions where isDeclared[Int(mention.path.number)] {
                    if let user = users[Int(mention.unit)] { give(mention.path, .init(user: user, isOutside: mention.isOutside)) }
                }
            }
        }
        passed = .init(places: places, empty: .init(target: unit, owner: unit.package, name: unit.package)) { give in
            for digest in digests.values {
                for member in digest.members where isPassed[Int(member.name.number)] && member.access == .public {
                    give(member.name, .init(target: member.target, owner: member.owner, name: member.name))
                }
            }
        }
    }

    mutating func findings(in id: Census.Repository.ID) -> [Census.Finding] {
        guard let digest = digests[id], let repository = turn.repositories[id], repository.isRead, repository.isNamed else { return [] }
        var findings = Set(relayed(id, digest))
        if let held = repository.class, Self.classes.contains(held), !turn.unread.contains(id) {
            findings.formUnion(used(digest, level: held == .atom || held == .standard ? .warning : .error))
        }
        return Array(findings)
    }
}

extension Census.Usage.Judge {
    func repository(of package: Census.Usage.Symbol) -> Census.Usage.Repository? {
        turn.repositories[Census.Usage.Taking.repository(of: .init(symbols[package]))]
    }

    func isNamed(_ package: Census.Usage.Symbol) -> Bool { repository(of: package)?.isNamed ?? false }

    func isRead(_ package: Census.Usage.Symbol) -> Bool { repository(of: package)?.isRead ?? false }

    func add(_ user: Census.Usage.Unit, to reach: inout Reach, in digest: Census.Usage.Digest) {
        if user.package != reach.package {
            reach.others.insert(user.package)
        } else if digest.kinds[user] != .test {
            reach.isOwn = true
        }
    }

    func reach(of member: Census.Usage.Digest.Member, in digest: Census.Usage.Digest) -> Reach {
        var reach = Reach(package: member.target.package)
        guard let place = turn.graph.place(of: member.target) else { return reach }
        for user in named[member.base] where turn.graph.isSeen(place, by: user) {
            add(turn.graph.units[user], to: &reach, in: digest)
            if reach.isSettled { break }
        }
        return reach
    }

    func reach(of declaration: Census.Usage.Digest.Declaration, members: [Int], in digest: Census.Usage.Digest) -> Reach {
        var reach = Reach(package: declaration.target.package)
        for pair in typed[declaration.path] where pair.declaring == declaration.target {
            add(pair.user, to: &reach, in: digest)
            if reach.isSettled { return reach }
        }
        guard let place = turn.graph.place(of: declaration.target) else { return reach }
        for mention in mentioned[declaration.path] where turn.graph.isSeen(place, by: mention.user) && (mention.user != place || mention.isOutside) {
            add(turn.graph.units[mention.user], to: &reach, in: digest)
            if reach.isSettled { return reach }
        }
        for member in members.lazy.map({ digest.members[$0] }) where member.kind != .`init` && member.kind != .subscript {
            for user in named[member.base] where turn.graph.isSeen(place, by: user) && turn.graph.units[user].package != reach.package {
                add(turn.graph.units[user], to: &reach, in: digest)
                if reach.isSettled { return reach }
            }
        }
        return reach
    }

    func lower(_ member: Census.Usage.Digest.Member) -> Candidate? {
        guard let chain = member.chain, let name = member.passed else { return nil }
        let text = symbols[chain]
        var found: Candidate?
        for candidate in passed[name] where candidate.target.package != member.target.package && turn.graph.sees(member.target, candidate.target) {
            let owner = symbols[candidate.owner]
            guard owner == text || owner.hasSuffix("." + text) else { continue }
            if found != nil { return nil }
            found = candidate
        }
        return found
    }

    func isImplicit(_ member: Census.Usage.Digest.Member, inheriting inherited: [Census.Usage.Digest.Owner: Set<Census.Usage.Symbol>]) -> Bool {
        if member.isImplicit { return true }
        if let last = member.last, turn.requirements[last] != nil { return true }
        for conformance in inherited[.init(package: member.target.package, path: member.owner)] ?? [] {
            guard let required = turn.requirements[conformance] ?? witnessed[conformance] else { return true }
            if required.contains(member.base) { return true }
        }
        return false
    }

    func written(_ owner: Census.Usage.Symbol, _ name: Census.Usage.Symbol) -> String {
        let (owner, name) = (symbols[owner], symbols[name])
        return owner.isEmpty ? name : "\(owner).\(name)"
    }

    func used(_ digest: Census.Usage.Digest, level: Census.Finding.Move.Level) -> [Census.Finding] {
        var findings: [Census.Finding] = []
        var inherited: [Census.Usage.Digest.Owner: Set<Census.Usage.Symbol>] = [:]
        for each in digest.inherited { inherited[each.owner, default: []].insert(each.type) }
        let owned = Dictionary(grouping: digest.members.indices) {
            Census.Usage.Digest.Owner(package: digest.members[$0].target.package, path: digest.members[$0].owner)
        }
        var alone: Set<Census.Usage.Digest.Owner> = []
        var dead: Set<Census.Usage.Digest.Owner> = []
        for declaration in digest.declarations
        where declaration.kind != .macro && declaration.kind != .typealias && digest.kinds[declaration.target] == .regular {
            let own = Census.Usage.Digest.Owner(package: declaration.target.package, path: declaration.path)
            let enclosing = Census.Usage.Digest.Owner(package: declaration.target.package, path: declaration.enclosing)
            let (isAlone, isDead) = (alone.contains(enclosing), dead.contains(enclosing))
            if isAlone { alone.insert(own) }
            if isDead { dead.insert(own) }
            guard !isAlone || !isDead, declaration.kind == .protocol || (inherited[own] ?? []).allSatisfy({ witnessed[$0] != nil }) else { continue }
            if let last = declaration.last, turn.associated.contains(last), !(inherited[enclosing] ?? []).isEmpty { continue }
            let reach = reach(of: declaration, members: owned[own] ?? [], in: digest)
            let path = symbols[declaration.path]
            if !isAlone, let user = reach.only, isNamed(user) {
                alone.insert(own)
                findings.append(single(declaration.target, path, declaration.file, declaration.line, user: user, level: level))
            } else if !isDead, reach.isNone {
                dead.insert(own)
                findings.append(unreached(declaration.target, path, declaration.file, declaration.line, level: level))
            }
        }
        for member in digest.members where digest.kinds[member.target] == .regular {
            let isImplicit = isImplicit(member, inheriting: inherited)
            guard !isImplicit || member.kind == .`init` else { continue }
            let own = Census.Usage.Digest.Owner(package: member.target.package, path: member.owner)
            let lower = lower(member)
            let isForwarding = member.access == .public && lower != nil
            let isJudged = !isImplicit && (!alone.contains(own) || !dead.contains(own))
            guard isForwarding || isJudged else { continue }
            let reach = reach(of: member, in: digest)
            let path = written(member.owner, member.name)
            if isJudged, !dead.contains(own), reach.isNone {
                findings.append(unreached(member.target, path, member.file, member.line, level: level))
            }
            guard let user = reach.only, isNamed(user) else { continue }
            if isJudged, !alone.contains(own), member.access != .private, lower == nil {
                findings.append(single(member.target, path, member.file, member.line, user: user, level: level))
            }
            if isForwarding, let lower, isNamed(lower.target.package), isRead(user) {
                findings.append(forwarded(member, path, to: lower, user: user))
            }
        }
        return findings
    }

    func single(
        _ target: Census.Usage.Unit,
        _ declaration: String,
        _ file: Census.Usage.Symbol,
        _ line: UInt32,
        user: Census.Usage.Symbol,
        level: Census.Finding.Move.Level
    ) -> Census.Finding {
        .init(
            rule: .single,
            package: .init(symbols[target.package]),
            detail: "\(symbols[target.target]): \(declaration) is used by \(symbols[user]) alone",
            move: .init(
                declaration: declaration,
                file: .init(rawValue: symbols[file]),
                line: Int(line),
                replacement: symbols[user],
                users: [symbols[user]],
                level: level
            )
        )
    }

    func unreached(
        _ target: Census.Usage.Unit,
        _ declaration: String,
        _ file: Census.Usage.Symbol,
        _ line: UInt32,
        level: Census.Finding.Move.Level
    ) -> Census.Finding {
        .init(
            rule: .unreached,
            package: .init(symbols[target.package]),
            detail: "\(symbols[target.target]): \(declaration) is reached by no product and no other package's test",
            move: .init(declaration: declaration, file: .init(rawValue: symbols[file]), line: Int(line), replacement: "delete", users: [], level: level)
        )
    }

    func forwarded(_ member: Census.Usage.Digest.Member, _ declaration: String, to lower: Candidate, user: Census.Usage.Symbol) -> Census.Finding {
        let replacement = written(lower.owner, lower.name)
        return .init(
            rule: .forwarded,
            package: .init(symbols[member.target.package]),
            detail: "\(symbols[member.target.target]): \(declaration) only passes on to \(replacement); its one user \(symbols[user]) calls that",
            move: .init(
                declaration: declaration,
                file: .init(rawValue: symbols[member.file]),
                line: Int(member.line),
                replacement: replacement,
                users: [symbols[user]],
                level: .error
            )
        )
    }
}

extension Census.Usage.Judge {
    func unit(_ target: Census.Revision.Exposed) -> Census.Usage.Unit? {
        guard let package = symbols.find(target.package.underlying), let name = symbols.find(target.target.underlying) else { return nil }
        return .init(package: package, target: name)
    }

    mutating func offer(of unit: Census.Usage.Unit) -> Offer {
        if let known = offers[unit] { return known }
        let digest = digests[Census.Usage.Taking.repository(of: .init(symbols[unit.package]))]
        if let digest {
            for target in digest.kinds.keys { offers[target] = .init(isKept: digest.kinds[target] == .macro) }
            for target in digest.conforming { offers[target, default: .init()].isKept = true }
            for declaration in digest.declarations {
                offers[declaration.target, default: .init()].paths.insert(declaration.path)
                if declaration.kind == .macro { offers[declaration.target, default: .init()].isKept = true }
            }
            for member in digest.members where member.access == .public {
                offers[member.target, default: .init()].bases.insert(member.base)
                if member.isOperator { offers[member.target, default: .init()].isKept = true }
            }
        }
        let made = offers[unit] ?? .init()
        offers[unit] = made
        return made
    }

    mutating func relayed(_ id: Census.Repository.ID, _ digest: Census.Usage.Digest) -> [Census.Finding] {
        var findings: [Census.Finding] = []
        var names: [Census.Usage.Unit: Set<Census.Usage.Symbol>] = [:]
        for name in digest.names { names[digest.units[Int(name.unit)], default: []].insert(name.base) }
        var written: [Census.Usage.Unit: Set<Census.Usage.Unit>] = [:]
        for each in digest.written { written[digest.units[Int(each.unit)], default: []].insert(each.declaring) }
        var mentions: [Census.Usage.Unit: Set<Census.Usage.Symbol>] = [:]
        for mention in digest.mentions { mentions[digest.units[Int(mention.unit)], default: []].insert(mention.path) }

        for located in taking.dependencies[id] ?? [] {
            let consumer = located.dependency.package
            guard let provider = located.from, turn.repositories[Census.Usage.Taking.repository(of: provider)]?.isRead == true else { continue }
            let taken = taking.taken(by: located)
            let sources = Set(taken.sources.compactMap { unit($0.target) })
            guard !sources.isEmpty else { continue }
            var within: Set<Census.Usage.Unit> = []
            var below: Set<Census.Usage.Unit> = []
            for target in Set(taken.targets.values.joined().compactMap { unit($0) }) {
                for seen in turn.graph.below(target) {
                    if symbols[seen.package] == provider.underlying { within.insert(seen) } else { below.insert(seen) }
                }
            }
            var lower: Set<Census.Usage.Symbol> = []
            for source in sources { lower.formUnion((written[source] ?? []).filter(below.contains).map(\.package)) }
            guard lower.count == 1, let replacement = lower.first, symbols[replacement] != consumer.underlying, isNamed(replacement) else { continue }
            let modules = taking.exported[consumer] ?? []
            let offered = within.map { offer(of: $0) }
            guard !offered.contains(where: \.isKept),
                !within.contains(where: { modules.contains(Census.Traits.module(symbols[$0.target])) }),
                !sources.contains(where: { source in (written[source] ?? []).contains { symbols[$0.package] == provider.underlying } }),
                !sources.contains(where: { source in offered.contains { !(names[source] ?? []).isDisjoint(with: $0.bases) } })
            else { continue }
            let spelled = sources.reduce(into: Set<Census.Usage.Symbol>()) { $0.formUnion(mentions[$1] ?? []) }
                .filter { path in offered.contains { $0.paths.contains(path) } }
            guard spelled.allSatisfy({ path in below.contains { offer(of: $0).paths.contains(path) } }) else { continue }
            findings.append(
                .init(
                    rule: .relayed,
                    package: consumer,
                    detail: "\(provider.underlying): taken only for what \(symbols[replacement]) offers",
                    move: .init(
                        declaration: "the dependency on \(provider.underlying)",
                        file: nil,
                        line: 0,
                        replacement: symbols[replacement],
                        users: [consumer.underlying],
                        level: .error
                    )
                )
            )
        }
        return findings
    }
}
