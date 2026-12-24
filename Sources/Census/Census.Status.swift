public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census {
    @Coded
    @Memberwise
    public struct Status: Hashable, Sendable {
        public let packages: Cardinal
        public let platforms: [Platform]
        @Default([]) public let exceptions: [Census.Exception.Held]
        public let work: Cardinal
    }
}

extension Census.Status {
    public init(packages: Cardinal, checks: [Census.Check], exceptions: [Census.Exception.Held] = [], work: Cardinal) {
        func count(_ held: [Census.Check], _ outcome: Census.Check.Outcome) -> Cardinal {
            Cardinal(UInt(held.count { $0.outcome == outcome }))
        }
        self.init(
            packages: packages,
            platforms: Census.Check.Kind.allCases.compactMap { kind in
                let held = checks.filter { $0.kind == kind }.map { $0.judged(by: exceptions) }
                guard !held.isEmpty else { return nil }
                return Platform(
                    kind: kind,
                    passed: count(held, .passed),
                    buildsOnly: count(held, .buildsOnly),
                    doesNotApply: count(held, .doesNotApply),
                    failed: count(held, .failed),
                    notMeasured: count(held, .notMeasured),
                    unexcepted: Cardinal(UInt(held.count { $0.state == .excepted && $0.outcome != .doesNotApply }))
                )
            },
            exceptions: exceptions,
            work: work
        )
    }
}

extension Census.Status: JSON.Coded {}
