import Time

extension Bool {
    init(unread kind: Census.Check.Kind, state: Census.Check.State, detail: String, at: Time.Instant) {
        guard state == .green || state == .red else {
            self = false
            return
        }
        switch kind {
        case .settings: self = at.seconds < Census.Check.Kind.settingsChanged.seconds
        case .readme: self = state == .red && detail.split(separator: ", ").allSatisfy { $0.hasPrefix("README-INTERFACE-STALE ") }

        case .conformances:
            let found = Int(counted: "possible and missing", in: detail) + Int(counted: "declared and inferred", in: detail)
            self = found == 0 && Int(counted: "not asked", in: detail) > 0

        case .linux, .macos, .windows, .embedded, .linuxRelease, .linuxDefault, .allocations, .validate, .hops, .hidden, .interface, .coverage,
            .ios, .tvos, .watchos, .visionos, .lint, .growth, .replay:
            self = false
        }
    }
}
