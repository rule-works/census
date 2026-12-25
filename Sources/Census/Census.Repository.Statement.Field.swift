extension Census.Repository.Statement {
    public enum Field: String, CaseIterable, Hashable, Sendable {
        case `class`
        case governs
        case readme
        case vendor
        case clash
        case platforms
        case embeddedTarget = "embedded-target"
        case upstream
        case matches
        case baselines
        case ci
        case role
        case latest
        case organization
        case layer
        case proof
        case differences
        case tagged
        case names
        case later
        case exceptions
    }
}
