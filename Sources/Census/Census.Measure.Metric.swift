public import JSON

extension Census.Measure {
    // UNFROZEN: The metrics; gains a case for each new one.
    public enum Metric: String, CaseIterable, Hashable, Sendable {
        case files
        case targets
        case types
        case dependencies
        case findings
        case allocations
        case switches
        case spawns
        case wall
        case cpu
        case compile
        case score
        case instructions
    }
}

extension Census.Measure.Metric {
    public static let timed: [Self] = [.wall, .cpu, .compile, .allocations, .score, .instructions]

    public static let judged: [Self] = [.allocations, .instructions]

    public var unit: String { String(unit: self) }
}

extension String {
    init(unit metric: Census.Measure.Metric) {
        self =
            switch metric {
            case .files: "Swift files"
            case .targets: "targets"
            case .types: "public types"
            case .dependencies: "outside dependencies"
            case .findings: "findings"
            case .allocations: "allocations"
            case .switches: "functions that can change executor"
            case .spawns: "functions that start a task"
            case .wall: "ns of wall time"
            case .cpu: "ns of CPU time"
            case .compile: "ms of the compiler's CPU time"
            case .score: "millionths of the full score"
            case .instructions: "instructions"
            }
    }
}

extension Census.Measure.Metric: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Measure.Metric: JSON.Coded {}
