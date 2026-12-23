import Product_Macro

extension Census.Interface {
    @Memberwise
    public struct Shift: Hashable, Sendable {
        public let entry: Entry
        public let count: Int
    }
}

extension Census.Interface {
    public func shifts(since earlier: Self) -> [Shift] { shifts(since: earlier.entries) }

    public func shifts(since held: [Entry]) -> [Shift] {
        let isManifestRead = held.contains { $0.module == Entry.manifest }
        var counts: [Entry: Int] = [:]
        for entry in held { counts[entry, default: 0] -= 1 }
        var order: [Entry] = []
        for entry in entries where isManifestRead || entry.module != Entry.manifest {
            if counts[entry] == nil { order.append(entry) }
            counts[entry, default: 0] += 1
        }
        var seen: Set<Entry> = []
        return (held + order).compactMap { entry in
            guard seen.insert(entry).inserted, let count = counts[entry], count != 0 else { return nil }
            return Shift(entry: entry, count: count)
        }
    }
}
