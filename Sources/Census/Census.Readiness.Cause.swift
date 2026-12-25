public import JSON

extension Census.Readiness {
    // UNFROZEN: a check's key gains an input, and with it a cause.
    public enum Cause: String, CaseIterable, Hashable, Sendable {
        case code = "own code"
        case beneath = "code beneath"
        case compiler
        case machine
        case check
        case outside = "package from outside"
        case unmeasured = "never measured"
    }
}

extension Census.Readiness.Cause: JSON.Coded {}
