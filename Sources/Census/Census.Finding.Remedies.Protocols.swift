import Package
import Tagged

extension Census.Finding.Remedies {
    struct Protocols: Sendable {
        let declared: [String: [String]]
        let requirements: [String: Set<String>]
        let conformed: [Owner: [String]]
        let types: Set<Owner>
    }
}

extension Census.Finding.Remedies.Protocols {

    static let equalities: Set<String> = ["==(_:_:)", "hash(into:)"]

    static let kinds: Set<Census.Declaration.Kind> = [.struct, .enum, .class, .actor]

    func declares(_ member: Census.Member) -> Bool {
        types.contains(.init(package: member.package, path: member.owner))
    }

    static let standard: [String: Set<String>] = [
        "Equatable": ["==(_:_:)"],
        "Hashable": ["==(_:_:)", "hash(into:)", "hashValue"],
        "Comparable": ["<(_:_:)", "<=(_:_:)", ">(_:_:)", ">=(_:_:)", "==(_:_:)"],
        "Identifiable": ["id"],
        "CustomStringConvertible": ["description"],
        "CustomDebugStringConvertible": ["debugDescription"],
        "LosslessStringConvertible": ["init(_:)", "description"],
        "RawRepresentable": ["rawValue", "init(rawValue:)"],
        "CaseIterable": ["allCases"],
        "Encodable": ["encode(to:)"],
        "Decodable": ["init(from:)"],
        "Codable": ["encode(to:)", "init(from:)"],
        "Error": ["localizedDescription"],
        "LocalizedError": ["errorDescription", "failureReason", "recoverySuggestion", "helpAnchor"],
        "Sequence": ["makeIterator()", "underestimatedCount"],
        "IteratorProtocol": ["next()"],
        "AsyncSequence": ["makeAsyncIterator()"],
        "AsyncIteratorProtocol": ["next()", "next(isolation:)"],
        "Collection": ["startIndex", "endIndex", "index(after:)", "subscript(_:)", "count", "isEmpty", "indices"],
        "BidirectionalCollection": ["startIndex", "endIndex", "index(after:)", "index(before:)", "subscript(_:)"],
        "RandomAccessCollection": ["startIndex", "endIndex", "index(after:)", "index(before:)", "subscript(_:)", "count"],
        "MutableCollection": ["startIndex", "endIndex", "index(after:)", "subscript(_:)"],
        "Strideable": ["distance(to:)", "advanced(by:)"],
        "AdditiveArithmetic": ["zero", "+(_:_:)", "-(_:_:)"],
        "Numeric": ["zero", "magnitude", "init(exactly:)", "+(_:_:)", "-(_:_:)", "*(_:_:)", "*=(_:_:)"],
        "ExpressibleByNilLiteral": ["init(nilLiteral:)"],
        "ExpressibleByBooleanLiteral": ["init(booleanLiteral:)"],
        "ExpressibleByIntegerLiteral": ["init(integerLiteral:)"],
        "ExpressibleByFloatLiteral": ["init(floatLiteral:)"],
        "ExpressibleByStringLiteral": ["init(stringLiteral:)", "init(extendedGraphemeClusterLiteral:)", "init(unicodeScalarLiteral:)"],
        "ExpressibleByStringInterpolation": ["init(stringInterpolation:)", "init(stringLiteral:)"],
        "ExpressibleByArrayLiteral": ["init(arrayLiteral:)"],
        "ExpressibleByDictionaryLiteral": ["init(dictionaryLiteral:)"],
    ]

    init(declarations: [Census.Declaration], extensions: [Census.Extension], members: [Census.Member]) {
        var declared: [String: [String]] = [:]
        var paths: [Census.Declaration.Path: String] = [:]
        var conformed: [Owner: [String]] = [:]
        var types: Set<Owner> = []
        for declaration in declarations {
            let owner = Owner(package: declaration.package, path: declaration.path)
            if Self.kinds.contains(declaration.kind) { types.insert(owner) }
            if declaration.kind == .protocol, let name = declaration.path.components.last {
                declared[name, default: []] += declaration.inherits.map(Self.name)
                paths[declaration.path] = name
                conformed[owner, default: []].append(name)
            }
            conformed[owner, default: []] += declaration.inherits.map(Self.name)
        }
        for added in extensions {
            conformed[.init(package: added.package, path: added.extended), default: []] += added.conformances.map(Self.name)
        }
        var requirements: [String: Set<String>] = [:]
        for member in members where !member.isInExtension {
            guard let name = paths[member.owner] else { continue }
            requirements[name, default: []].insert(member.name)
        }
        self.init(declared: declared, requirements: requirements, conformed: conformed, types: types)
    }

    static func name(_ written: String) -> String {
        let bare = written.prefix { $0 != "<" }
        let last = bare.split { !($0.isLetter || $0.isNumber || $0 == "_") }.last ?? ""
        return String(last)
    }

    func require(_ member: Census.Member) -> Bool {
        var pending = conformed[.init(package: member.package, path: member.owner)] ?? []
        var seen: Set<String> = []
        while let next = pending.popLast() {
            guard seen.insert(next).inserted else { continue }
            if let inherited = declared[next] {
                if requirements[next]?.contains(member.name) == true { return true }
                pending += inherited
            } else if Self.standard[next]?.contains(member.name) == true {
                return true
            }
        }
        return false
    }
}
