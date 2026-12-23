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
    init(_ check: Census.Check) {
        self =
            switch check.state {
            case .excepted: .excepted
            case .notbuilt, .notrun: .unmeasured
            case .green: check.outcome == .notMeasured ? .unmeasured : .red
            case .red, .empty, .offplatform: .red
            }
    }
}

extension Census.Readiness.Reason.State: JSON.Coded {}
