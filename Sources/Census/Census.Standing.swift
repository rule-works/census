public import Git
import Product_Macro
public import Time

extension Census {
    @Memberwise
    public struct Standing: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID?
        public let state: State
        @Default([]) public let failed: [Census.Readiness.Reason]
        @Default([]) public let waiting: [Census.Readiness.Reason]
        public var beneath: [Census.Repository.ID] = []
        public var readied: Time.Instant? = nil
    }
}

extension Census.Standing {
    public var isReady: Bool { Bool(ready: self) }
}

extension Bool {
    init(ready standing: Census.Standing) {
        self = standing.state == .ready && standing.beneath.isEmpty
    }
}

extension Census.Standing {
    func attributed(beneath failing: Set<Census.Check.Kind>) -> Self {
        .init(
            repository: repository,
            head: head,
            state: state,
            failed: failed.map { reason in
                if case .check(let kind) = reason.kind, failing.contains(kind) { return reason.because([.beneath]) }
                return reason.because([.code])
            },
            waiting: waiting,
            beneath: beneath,
            readied: readied
        )
    }
}
