public import JSON

extension Census.Readiness.Reason {
    public enum State: String, CaseIterable, Hashable, Sendable {
        case red
        case excepted
        case unmeasured
        case missing
    }
}

extension Census.Readiness.Reason.State {
    init(_ state: Census.Check.State) {
        self =
            switch state {
            case .excepted: .excepted
            case .notbuilt, .notrun: .unmeasured
            case .green, .red, .empty, .offplatform: .red
            }
    }
}

extension Census.Readiness.Reason.State: JSON.Coded {}
