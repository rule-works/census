public import JSON

extension Census.Standing {
    public enum State: String, CaseIterable, Hashable, Sendable {
        case ready
        case notReady = "not ready"
        case rechecking
    }
}

extension Census.Standing.State: JSON.Coded {}
