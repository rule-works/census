public import Time

extension Census.Run {
    public struct Reading: Hashable, Sendable {
        public let name: String
        public let at: Time.Instant
        public var revisions: [Census.Revision.Facts]
        public var resolved: [Census.Reference.Resolved]
        public var unresolved: [Census.Reference.Unresolved]
        public var apart: Bool

        public init(
            name: String,
            at: Time.Instant,
            revisions: [Census.Revision.Facts],
            resolved: [Census.Reference.Resolved] = [],
            unresolved: [Census.Reference.Unresolved] = [],
            apart: Bool = false
        ) {
            self.name = name
            self.at = at
            self.resolved = resolved
            self.unresolved = unresolved
            self.revisions = revisions
            self.apart = apart
        }
    }
}

extension Census.Run.Reading {
    public init(judging reading: Self) {
        self = reading
        var resolved: [Census.Package.ID: [Census.Reference.Resolved]] = [:]
        for reference in reading.resolved { resolved[reference.package, default: []].append(reference) }
        let uses = Census.Body.Uses(reading.resolved)
        let users = Census.Part.Users(reading.resolved, of: reading.revisions)
        for index in revisions.indices {
            let facts = revisions[index]
            let read = facts.packages.flatMap { resolved[$0.id] ?? [] }
            revisions[index].bodies = .init(general: facts, resolved: read, uses: uses)
            revisions[index].parts = .init(parted: facts, resolved: read, users: users)
            revisions[index].passages = .init(untested: facts)
        }
    }
}
