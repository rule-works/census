import Product_Macro
public import Sweep
public import Tagged
public import Time

extension Census.Standing {
    @Memberwise
    public struct Setting: Hashable, Sendable {
        public let kind: Census.Check.Kind
        public let compiler: String
        public let machine: String
        public let check: String
        @Default([:]) public let outside: [String: String]
        @Default([:]) public let apart: [Census.Repository.ID: [String: String]]
        public let run: String
        public let at: Time.Instant
    }
}

extension Census.Standing.Setting {
    static let unresolved = "unresolved"

    public static func pins(_ text: some StringProtocol) -> [String: String] {
        Dictionary(
            text.split(separator: " ").compactMap { pin in
                pin.lastIndex(of: "@").map { (String(pin[..<$0]), String(pin[pin.index(after: $0)...])) }
            },
            uniquingKeysWith: { first, _ in first }
        )
    }

    public init?(
        _ kind: Census.Check.Kind,
        measurements: [(repository: Census.Repository.ID, measurement: Sweep::Sweep.Measurement)],
        run: String,
        at: Time.Instant
    ) {
        let named = measurements.map(\.measurement).filter { !$0.compiler.isEmpty && !$0.machine.isEmpty && !$0.check.isEmpty }
        guard let most = Self.most(named.map { [$0.compiler, $0.machine, $0.check] }) else { return nil }
        let pinned = measurements.map { (repository: $0.repository, pins: Self.pins($0.measurement.outside).filter { $0.value != Self.unresolved }) }
        let versions = Dictionary(grouping: pinned.flatMap(\.pins), by: \.key)
        let outside = versions.compactMapValues { pins in Self.most(pins.map { [$0.value] })?.first }
        var apart: [Census.Repository.ID: [String: String]] = [:]
        for (repository, pins) in pinned {
            let own = pins.filter { outside[$0.key] != $0.value }
            if !own.isEmpty { apart[.init(repository.underlying.lowercased())] = own }
        }
        self.init(kind: kind, compiler: most[0], machine: most[1], check: most[2], outside: outside, apart: apart, run: run, at: at)
    }

    init?(until kind: Census.Check.Kind, newest rows: [Census.Measured]) {
        let rows = rows.sorted { ($0.at.seconds, $0.repository.underlying) < ($1.at.seconds, $1.repository.underlying) }
        guard let newest = rows.last,
            let most = Self(kind, measurements: rows.map { ($0.repository, $0.measurement) }, run: newest.run, at: newest.at)
        else { return nil }
        self.init(kind: kind, compiler: most.compiler, machine: most.machine, check: most.check, outside: most.outside, run: most.run, at: most.at)
    }

    private static func most(_ values: [[String]]) -> [String]? {
        var counts: [[String]: (count: Int, first: Int)] = [:]
        for (index, value) in values.enumerated() { counts[value, default: (0, index)].count += 1 }
        return counts.max { ($0.value.count, $1.value.first) < ($1.value.count, $0.value.first) }?.key
    }
}

extension [String: String] {
    init(present pins: Self, of repository: Census.Repository.ID, in setting: Census.Standing.Setting) {
        let unresolved = Census.Standing.Setting.unresolved
        let own = setting.apart[repository] ?? [:]
        self.init(
            uniqueKeysWithValues: pins.map { name, version in
                (name, version == unresolved ? version : own[name] ?? setting.outside[name] ?? unresolved)
            }
        )
    }
}

extension Array where Element == Census.Readiness.Cause {
    init(_ held: Sweep::Sweep.Measurement, present: Sweep::Sweep.Measurement) {
        let parts: [(cause: Census.Readiness.Cause, differs: Bool)] = [
            (.code, held.content != present.content),
            (.beneath, held.beneath != present.beneath),
            (.compiler, held.compiler != present.compiler),
            (.machine, held.machine != present.machine),
            (.check, held.check != present.check),
            (.outside, held.outside != present.outside),
        ]
        self = parts.filter(\.differs).map(\.cause)
    }
}
