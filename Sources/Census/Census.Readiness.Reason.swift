import Coder_Macros
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Readiness {
    @Coded
    @Memberwise
    public struct Reason: Hashable, Sendable {
        public let kind: Kind
        public let state: State
        public let text: String
        @Absent([]) @Default([]) public let causes: [Census.Readiness.Cause]
    }
}

extension Census.Readiness.Reason: CustomStringConvertible {
    public var description: String { kind == .head ? text : "\(kind): \(text)" }
}

extension Census.Readiness.Reason {
    public static var headless: Self { .init(kind: .head, state: .missing, text: "no head read") }

    public static var unread: Self { .init(kind: .head, state: .missing, text: "waiting for a reading of its head") }

    public static func unchecked(_ kind: Census.Check.Kind) -> Self {
        .init(kind: .check(kind), state: .missing, text: "waiting for a result of its present inputs")
    }

    public var isFailing: Bool { state == .red || state == .excepted }

    public var isAwaited: Bool { state == .missing || (state == .unmeasured && kind == .check(.lint)) }

    public func because(_ causes: [Census.Readiness.Cause]) -> Self {
        .init(kind: kind, state: state, text: text, causes: causes)
    }

    public static func beneath(failed: Bool) -> Self {
        .init(
            kind: .beneath,
            state: failed ? .red : .missing,
            text: failed ? "a package beneath it is not ready" : "a package beneath it is rechecking",
            causes: failed ? [.beneath] : []
        )
    }

    public static func unmeasured(_ tool: Census.Lint.Tool) -> Self { .init(kind: .check(.lint), state: .unmeasured, text: "\(tool) not measured") }

    public static func unmeasured(_ rule: Census.Rule) -> Self {
        .init(kind: .rule(rule), state: .unmeasured, text: Census.Controls.unmeasured)
    }

    public init(_ check: Census.Check, text: String) {
        self.init(kind: .check(check.kind), state: .init(check), text: text)
    }
}

extension Census.Readiness.Reason: JSON.Coded {}
