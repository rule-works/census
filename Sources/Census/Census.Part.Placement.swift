import Package
import Product_Macro
public import Tagged

extension Census.Part {
    @Memberwise
    struct Placement {
        let repository: Census.Repository.ID
        let package: Census.Package.ID
        let declared: Set<Census.Declaration.Path>
        let types: Set<String>
        let extended: Set<Census.Declaration.Path>
        let peer: [Census.Declaration.Path: Set<Census.Package.ID>]
        let needed: [String: Set<Census.Package.ID>]
        let taken: [String: Set<Census.Reference.Declaring>]
        let beneath: Census.Part.Beneath
    }
}

extension Census.Part.Placement {
    static func standing(_ parts: [[String]], in placement: Self) -> [[String]] {
        let needs = parts.map { keys in keys.reduce(into: Set<Census.Package.ID>()) { $0.formUnion(placement.needed[$1] ?? []) } }
        let standing = parts.indices.filter { index in
            let glued = Self.peersAlone(parts[index], in: placement)
            guard Self.isPlaced(parts[index], in: placement) || glued != nil else { return true }
            var others: Set<Census.Package.ID> = []
            var targets: Set<Census.Reference.Declaring> = []
            for other in parts.indices where other != index {
                others.formUnion(needs[other])
                for key in parts[other] { targets.formUnion(placement.taken[key] ?? []) }
            }
            others.formUnion(Census.Part.Beneath.packages(under: targets, in: placement.beneath))
            return !needs[index].union(glued ?? []).isSubset(of: others)
        }
        .map { parts[$0] }
        return Self.isGlue(standing, in: placement) || Self.isPlatformGlue(standing, in: placement) ? [] : standing
    }

    private static func peersAlone(_ keys: [String], in placement: Self) -> Set<Census.Package.ID>? {
        var peers: Set<Census.Package.ID> = []
        for key in keys {
            guard key.hasPrefix("extension "), let found = Self.peers(of: key, in: placement), !found.contains(placement.package) else {
                return nil
            }
            peers.formUnion(found)
        }
        return peers
    }

    private static func isPlaced(_ keys: [String], in placement: Self) -> Bool {
        keys.contains { Self.isKind($0, in: placement) }
            && keys.allSatisfy { $0.hasPrefix("extension ") || Self.isKind($0, in: placement) }
    }

    private static func isKind(_ key: String, in placement: Self) -> Bool {
        let path = Census.Declaration.Path(dotted: key)
        guard placement.types.contains(key) || placement.declared.contains(path) else { return false }
        return Census.Declaration.Path(Swift.Array(path.components.dropLast())).isClaimed(by: placement.repository)
    }

    private static func isGlue(_ parts: [[String]], in placement: Self) -> Bool {
        var peers: Set<Census.Package.ID> = []
        for keys in parts {
            var extends = false
            for key in keys {
                if let found = Self.peers(of: key, in: placement) {
                    if found == [placement.package], Self.isKind(key, in: placement) { continue }
                    peers.formUnion(found)
                    extends = true
                } else if !Self.isKind(key, in: placement) {
                    return false
                }
            }
            guard extends else { return false }
        }
        return peers.count == 1
    }

    private static func isPlatformGlue(_ parts: [[String]], in placement: Self) -> Bool {
        parts.allSatisfy { keys in keys.allSatisfy { $0.hasPrefix("extension ") && Self.peers(of: $0, in: placement) == nil } }
    }

    private static func peers(of key: String, in placement: Self) -> Set<Census.Package.ID>? {
        let isExtension = key.hasPrefix("extension ")
        let path = Census.Declaration.Path(dotted: isExtension ? key.dropFirst("extension ".count) : key[...])
        if isExtension { return placement.peer[path] }
        for length in stride(from: path.components.count, to: 0, by: -1) {
            let enclosing = Census.Declaration.Path(Swift.Array(path.components.prefix(length)))
            if placement.extended.contains(enclosing), !placement.types.contains(enclosing.description) { return placement.peer[enclosing] }
        }
        return nil
    }
}
