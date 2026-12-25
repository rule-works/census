import Product_Macro
public import Time

extension Census.Run {
    @Memberwise
    public struct Reading: Hashable, Sendable {
        public let name: String
        public let at: Time.Instant
        public var revisions: [Census.Revision.Facts]
        public var resolved: [Census.Reference.Resolved] = []
        public var unresolved: [Census.Reference.Unresolved] = []
        public var apart: Bool = false
        public var pieces: Int = 0
    }
}

extension Census.Run.Reading {
    public init(judging reading: Self, written: Set<Census.Parts.Written> = []) {
        self = reading
        var resolved: [Census.Package.ID: [Census.Reference.Resolved]] = [:]
        for reference in reading.resolved { resolved[reference.package, default: []].append(reference) }
        let uses = Census.Body.Uses(reading.resolved)
        let users = Census.Part.Users(reading.resolved, of: reading.revisions)
        let beneath = Census.Part.Beneath(reading.resolved)
        for index in revisions.indices {
            let facts = revisions[index]
            let read = facts.packages.flatMap { resolved[$0.id] ?? [] }
            revisions[index].bodies = .init(general: facts, resolved: read, uses: uses)
            revisions[index].parts = .init(parted: facts, resolved: read, users: users, beneath: beneath, written: written)
            revisions[index].passages = .init(untested: facts)
        }
    }
}

extension Census.Run.Reading {
    public func keeping(_ isKept: (Census.Repository.ID) -> Bool) -> Self {
        Self.keeping(self, isKept)
    }

    static func keeping(_ reading: Self, _ isKept: (Census.Repository.ID) -> Bool) -> Self {
        var kept = reading
        kept.revisions.removeAll { !isKept($0.revision.repository.id) }
        let packages = Set(kept.revisions.flatMap(\.packages).map(\.id))
        kept.resolved.removeAll { !packages.contains($0.package) }
        kept.unresolved.removeAll { !packages.contains($0.package) }
        return kept
    }
}
