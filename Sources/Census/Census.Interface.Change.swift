public import JSON
import JSON_Macros
import Product_Macro

extension Census.Interface {
    @Coded
    @Memberwise
    public struct Change: Hashable, Sendable {
        public let module: String
        public let kind: String
        public let name: String
        public let before: String?
        public let after: String?
        public let isBreaking: Bool
    }
}

extension Census.Interface.Change {
    public static func all(in shifts: [Census.Interface.Shift]) -> [Self] {
        var order: [Key] = []
        var pairs: [Key: (gone: [String], new: [String])] = [:]
        for shift in shifts {
            let key = Key(module: shift.entry.module, kind: shift.entry.kind, name: shift.entry.name)
            if pairs[key] == nil { order.append(key) }
            let written = Array(repeating: shift.entry.declaration, count: abs(shift.count))
            if shift.count < 0 { pairs[key, default: ([], [])].gone += written } else { pairs[key, default: ([], [])].new += written }
        }
        var whole: [String: Set<Substring>] = [:]
        for key in order where Census.Interface.Entry.types.contains(key.kind) {
            guard let pair = pairs[key], pair.gone.isEmpty != pair.new.isEmpty else { continue }
            whole[key.module, default: []].insert(key.name[...])
        }
        return order.flatMap { key -> [Self] in
            guard let (gone, new) = pairs[key], !key.lies(in: whole[key.module] ?? []) else { return [] }
            return (0..<max(gone.count, new.count)).map { index in
                let before = index < gone.count ? gone[index] : nil
                let after = index < new.count ? new[index] : nil
                return .init(
                    module: key.module,
                    kind: key.kind,
                    name: key.name,
                    before: before,
                    after: after,
                    isBreaking: breaks(key.kind, before: before, after: after)
                )
            }
        }
    }

    static func breaks(_ kind: String, before: String?, after: String?) -> Bool {
        switch kind {
        case Census.Interface.Entry.platform, Census.Interface.Entry.tools:
            guard let after else { return false }
            return before.map { numbers(in: $0).lexicographicallyPrecedes(numbers(in: after)) } ?? true

        case "enum.case":
            return true

        default:
            guard let before else { return false }
            return after.map { called($0) != called(before) } ?? true
        }
    }

    static func called(_ declaration: String) -> String {
        let frozen = "@frozen "
        return declaration.hasPrefix(frozen) ? String(declaration.dropFirst(frozen.count)) : declaration
    }

    static func numbers(in declaration: String) -> [Int] { declaration.split { !$0.isNumber }.compactMap { Int($0) } }
}

extension Census.Interface.Change: CustomStringConvertible {
    public var description: String {
        switch (before, after) {
        case (let before?, let after?): "\(kind) \(name) of \(module) was \(before) and is \(after)"
        case (_?, nil): "\(kind) \(name) of \(module) is gone"
        case (nil, _): "\(kind) \(name) of \(module) is new"
        }
    }
}

extension Census.Interface.Change: JSON.Coded {}
