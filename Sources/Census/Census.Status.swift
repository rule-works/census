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
        func count(_ held: [Census.Check], _ state: Census.Check.State) -> Cardinal {
            Cardinal(UInt(held.count { $0.state == state }))
        }
        self.init(
            packages: packages,
            platforms: Census.Check.Kind.allCases.compactMap { kind in
                let held = checks.filter { $0.kind == kind }
                guard !held.isEmpty else { return nil }
                return Platform(
                    kind: kind,
                    green: count(held, .green),
                    red: count(held, .red),
                    excepted: count(held, .excepted),
                    unexcepted: Cardinal(UInt(held.count { $0.state == .excepted && !exceptions.excepts($0.repository, from: kind) })),
                    empty: count(held, .empty),
                    offplatform: count(held, .offplatform),
                    unchecked: Cardinal(UInt(held.count { !$0.state.isVerdict }))
                )
            },
            exceptions: exceptions,
            work: work
        )
    }
}

extension Census.Status: JSON.Coded {}
