public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
public import Time

extension Census {
    @Coded
    public struct Check: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let kind: Kind
        public let state: State
        public let since: Time.Instant
        public let detail: String
        public let run: String
        public let at: Time.Instant

        public init(
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            kind: Kind,
            state: State,
            since: Time.Instant? = nil,
            detail: String,
            run: String,
            at: Time.Instant
        ) {
            self.repository = repository
            self.head = head
            self.kind = kind
            self.state = state
            self.since = since ?? at
            self.detail = detail
            self.run = run
            self.at = at
        }
    }
}

extension Census.Check {
    public init?(lint counts: [Census.Lint]) {
        guard let newest = counts.max(by: { $0.at.seconds < $1.at.seconds }) else { return nil }
        let held = counts.filter { $0.head == newest.head && $0.measured }
        let found = held.filter { $0.findings > 0 }
        self.init(
            repository: newest.repository,
            head: newest.head,
            kind: .lint,
            state: found.isEmpty ? .green : .red,
            detail: found.isEmpty ? "zero findings" : Census.Lint.named(found),
            run: newest.run,
            at: newest.at
        )
    }
}

extension Census.Check: JSON.Coded {}
