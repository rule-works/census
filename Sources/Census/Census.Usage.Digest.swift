import Git
import Package
import Package_Manager_Model
import Tagged

extension Census.Usage {
    struct Digest: Sendable {
        var symbols: [Symbol] = []
        var kinds: [Unit: Package::Package.Manifest.Target.Kind] = [:]
        var units: [Unit] = []
        var declarations: [Declaration] = []
        var members: [Member] = []
        var inherited: [Inherited] = []
        var conforming: [Unit] = []
        var associated: [Symbol] = []
        var names: [Name] = []
        var typed: [Typed] = []
        var written: [Written] = []
        var mentions: [Mention] = []
    }
}

extension Census.Usage.Digest {
    static let called: Set<String> = [
        "callAsFunction", "main", "wrappedValue", "projectedValue", "buildBlock", "buildExpression", "buildOptional", "buildEither",
        "buildArray", "buildPartialBlock", "buildFinalResult", "buildLimitedAvailability",
    ]

    static func base(_ name: String) -> String { String(name.prefix { $0 != "(" }) }

    static func bare(_ type: String) -> String {
        let plain = type.prefix { $0 != "<" }.drop { $0 == "@" }
        return String(plain.split(separator: " ").last?.split(separator: ".").last ?? "")
    }

    static func isWord(_ character: Character) -> Bool { character.isLetter || character == "_" }

    static func isImplicit(_ member: Census.Usage.Facts.Member, base: String, expanded: Set<String>) -> Bool {
        guard member.kind != .`init`, member.kind != .case, member.kind != .subscript, !member.isStored || member.isStatic else { return true }
        guard let first = base.first, isWord(first) else { return true }
        return called.contains(base) || expanded.contains(base)
    }

    init(_ facts: Census.Usage.Facts, in symbols: inout Census.Usage.Symbols) {
        var writer = Writer(symbols: symbols)
        symbols = .init()
        for target in facts.targets { kinds[writer.unit(target.id)] = target.kind }

        var expanded: [Census.Package.ID: Set<String>] = [:]
        var named: Set<Name> = []
        for (names, isUse) in [(facts.uses, true), (facts.calls, false)] {
            for name in names {
                let base = Self.base(name.name)
                let unit = writer.unit(name.target)
                if isUse, kinds[unit] == .macro { expanded[name.target.package, default: []].insert(base) }
                named.insert(.init(unit: writer.number(unit), base: writer.symbol(base)))
            }
        }
        names = Array(named)

        var inheriting: Set<Inherited> = []
        var associating: Set<Census.Usage.Symbol> = []
        declarations.reserveCapacity(facts.declarations.count)
        for declaration in facts.declarations {
            let path = writer.path(declaration.path)
            let target = writer.unit(declaration.target)
            for name in declaration.associated { associating.insert(writer.symbol(name)) }
            for type in declaration.inherits {
                inheriting.insert(.init(owner: .init(package: target.package, path: path.whole), type: writer.symbol(Self.bare(type))))
            }
            declarations.append(
                .init(
                    target: target,
                    path: path.whole,
                    enclosing: writer.symbol(declaration.path.components.dropLast().joined(separator: ".")),
                    last: path.last,
                    depth: UInt32(clamping: declaration.path.components.count),
                    kind: declaration.kind,
                    access: declaration.access,
                    file: writer.symbol(declaration.file.rawValue),
                    line: UInt32(clamping: declaration.line)
                )
            )
        }
        declarations.sort { $0.depth < $1.depth }
        associated = Array(associating)

        var conformers: Set<Census.Usage.Unit> = []
        for extended in facts.extensions {
            let target = writer.unit(extended.target)
            if !extended.conformances.isEmpty { conformers.insert(target) }
            for type in extended.conformances {
                inheriting.insert(
                    .init(owner: .init(package: target.package, path: writer.path(extended.extended).whole), type: writer.symbol(Self.bare(type)))
                )
            }
        }
        conforming = Array(conformers)
        inherited = Array(inheriting)

        members.reserveCapacity(facts.members.count)
        for member in facts.members {
            let owner = writer.path(member.owner)
            let base = Self.base(member.name)
            let parts = member.passes.split(separator: "|", omittingEmptySubsequences: false)
            let isPassing = parts.count == 2 && !parts[0].isEmpty && !parts[1].isEmpty
            members.append(
                .init(
                    target: writer.unit(member.target),
                    owner: owner.whole,
                    last: owner.last,
                    name: writer.symbol(member.name),
                    base: writer.symbol(base),
                    chain: isPassing ? writer.symbol(String(parts[0])) : nil,
                    passed: isPassing ? writer.symbol(String(parts[1])) : nil,
                    file: writer.symbol(member.file.rawValue),
                    line: UInt32(clamping: member.line),
                    kind: member.kind,
                    access: member.access,
                    isImplicit: Self.isImplicit(member, base: base, expanded: expanded[member.target.package] ?? []),
                    isOperator: member.name.first.map { !Self.isWord($0) } ?? false
                )
            )
        }

        var typing: Set<Typed> = []
        var writing: Set<Written> = []
        for reference in facts.references {
            let unit = writer.number(writer.unit(reference.target))
            let declaring = writer.unit(reference.declaring)
            let type = writer.path(reference.type)
            if !type.prefixes.isEmpty { writing.insert(.init(unit: unit, declaring: declaring)) }
            let isOwn = reference.target == reference.declaring
            let from = isOwn ? writer.text(reference.from) : ""
            for (path, text) in type.prefixes where !isOwn || !Self.isWithin(from, text) {
                typing.insert(.init(unit: unit, declaring: declaring, path: path))
            }
        }
        typed = Array(typing)
        written = Array(writing)

        var mentioning: Set<Mention> = []
        for mention in facts.mentions {
            let unit = writer.number(writer.unit(mention.target))
            let from = writer.text(mention.from)
            for (path, text) in writer.path(mention.chain).prefixes {
                mentioning.insert(.init(unit: unit, path: path, isOutside: !Self.isWithin(from, text)))
            }
        }
        mentions = Array(mentioning.filter { $0.isOutside || !mentioning.contains(.init(unit: $0.unit, path: $0.path, isOutside: true)) })

        units = writer.units
        self.symbols = Array(writer.held)
        symbols = writer.symbols
    }

    static func isWithin(_ from: String, _ outer: String) -> Bool {
        guard from.utf8.starts(with: outer.utf8) else { return false }
        return from.utf8.count == outer.utf8.count || from.utf8.dropFirst(outer.utf8.count).first == UInt8(ascii: ".")
    }
}
