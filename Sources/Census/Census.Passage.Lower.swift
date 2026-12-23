public import Tagged

extension Census.Passage {
    public struct Lower: Hashable, Sendable {
        let reached: [Census.Package.ID: Set<Census.Package.ID>]

        public init(_ taken: [Census.Package.ID: Set<Census.Package.ID>]) {
            var reached: [Census.Package.ID: Set<Census.Package.ID>] = [:]
            for package in taken.keys {
                var seen: Set<Census.Package.ID> = []
                var pending = [Census.Package.ID](taken[package] ?? [])
                while let next = pending.popLast() {
                    guard next != package, seen.insert(next).inserted else { continue }
                    pending += taken[next] ?? []
                }
                reached[package] = seen
            }
            self.reached = reached
        }
    }
}

extension Census.Passage.Lower {
    public static let none = Self([:])

    public var taken: Set<Census.Package.ID> { reached.values.reduce(into: []) { $0.formUnion($1) } }

    static func holds(_ lower: Census.Package.ID, under upper: Census.Package.ID, in packages: Self) -> Bool {
        packages.reached[upper]?.contains(lower) ?? false
    }
}
