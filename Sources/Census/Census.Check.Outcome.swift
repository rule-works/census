public import Cardinal
public import JSON

extension Census.Check {
    public enum Outcome: String, CaseIterable, Hashable, Sendable {
        case passed
        case buildsOnly = "builds-only"
        case doesNotApply = "does-not-apply"
        case failed
        case notMeasured = "not-measured"
    }
}

extension Census.Check.Outcome: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Check.Outcome {
    public var isPassing: Bool { Bool(passing: self) }
}

extension Bool {
    init(passing outcome: Census.Check.Outcome) {
        self =
            switch outcome {
            case .passed, .buildsOnly, .doesNotApply: true
            case .failed, .notMeasured: false
            }
    }
}

extension Census.Check.Outcome: JSON.Coded {
    public static var coder: JSON.Choice<Self> { JSON.Choice() }
}

extension Census.Check.Outcome: LosslessStringConvertible {
    public init?(_ description: String) {
        self.init(rawValue: description)
    }
}

extension Census.Check.Outcome {
    public init(state: Census.Check.State, kind: Census.Check.Kind, tests: Cardinal?, passed: Cardinal?, untested: String?) {
        self =
            switch state {
            case .green: kind.isPlatform ? .init(tests: tests, passed: passed, untested: untested) : .passed
            case .red: .failed
            case .empty, .offplatform: .doesNotApply
            case .excepted, .notbuilt, .notrun: .notMeasured
            }
    }

    init(tests: Cardinal?, passed: Cardinal?, untested: String?) {
        if let tests, let passed, tests > 0 {
            self = passed == tests ? .passed : .notMeasured
        } else {
            self = untested?.isEmpty == false ? .buildsOnly : .notMeasured
        }
    }
}
