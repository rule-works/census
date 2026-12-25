public import JSON
public import Time
extension Census.Check {
    // UNFROZEN: The kinds of check; gains a case for each new check.
    public enum Kind: String, CaseIterable, Hashable, Sendable {
        case linux
        case macos
        case windows
        case embedded
        case linuxRelease = "linux-release"
        case linuxDefault = "linux-default"
        case allocations
        case validate
        case hops
        case hidden
        case interface
        case coverage
        case conformances
        case laws
        case settings
        case readme
        case ios
        case tvos
        case watchos
        case visionos
        case lint
        case growth
        case replay
    }
}

extension Census.Check.Kind: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Check.Kind {
    public static let settingsChanged = Time.Instant(secondsSinceUnixEpoch: 1_798_051_528)
}

extension Census.Check.Kind {
    public var isPlatform: Bool { Bool(platform: self) }

    public var isGate: Bool { Bool(gate: self) }

    public var isBuild: Bool { isPlatform || self == .allocations }
}

extension Bool {
    init(platform kind: Census.Check.Kind) {
        self =
            switch kind {
            case .linux, .macos, .windows, .embedded, .linuxRelease, .linuxDefault, .ios, .tvos, .watchos, .visionos: true
            case .allocations, .validate, .hops, .hidden, .interface, .coverage, .conformances, .laws, .settings, .readme, .lint, .growth, .replay: false
            }
    }

    init(gate kind: Census.Check.Kind) {
        self =
            switch kind {
            case .linux, .macos, .windows, .embedded, .linuxRelease, .linuxDefault, .allocations, .validate: true
            case .hops, .hidden, .interface, .coverage, .conformances, .laws, .settings, .readme, .ios, .tvos, .watchos, .visionos, .lint, .growth, .replay: false
            }
    }
}

extension Census.Check.Kind: LosslessStringConvertible {
    public init?(_ description: String) {
        self.init(rawValue: description)
    }
}

extension Census.Check.Kind: JSON.Coded {
    public static var coder: JSON.Choice<Self> { JSON.Choice() }
}
