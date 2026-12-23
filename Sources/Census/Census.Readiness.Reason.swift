public import JSON
import JSON_Macros

extension Census.Readiness {
    @Coded
    public struct Reason: Hashable, Sendable {
        public let kind: Kind
        public let state: State
        public let text: String

        public init(kind: Kind, state: State, text: String) {
            self.kind = kind
            self.state = state
            self.text = text
        }
    }
}

extension Census.Readiness.Reason: CustomStringConvertible {
    public var description: String { kind == .head ? text : "\(kind): \(text)" }
}

extension Census.Readiness.Reason {
    public static var headless: Self { .init(kind: .head, state: .missing, text: "no head read") }

    public static func unchecked(_ kind: Census.Check.Kind) -> Self { .init(kind: .check(kind), state: .missing, text: "no check") }

    public static func unmeasured(_ tool: Census.Lint.Tool) -> Self { .init(kind: .check(.lint), state: .unmeasured, text: "\(tool) not measured") }

    public init(_ state: Census.Check.State, of kind: Census.Check.Kind, text: String) {
        self.init(kind: .check(kind), state: .init(state), text: text)
    }
}

extension Census.Readiness.Reason: JSON.Coded {}
