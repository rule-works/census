public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Readiness {
    @Coded
    @Memberwise
    public struct Wait: Hashable, Sendable {
        public let cause: Cause
        public let packages: Cardinal
    }
}

extension Census.Readiness.Wait: JSON.Coded {}

extension Array where Element == Census.Readiness.Wait {
    public init(_ readiness: [Census.Readiness]) {
        let waited = readiness.map { Set($0.reasons.filter(\.isAwaited).flatMap(\.causes)) }
        self = Census.Readiness.Cause.allCases.compactMap { cause in
            let packages = waited.count { $0.contains(cause) }
            return packages == 0 ? nil : .init(cause: cause, packages: Cardinal(UInt(packages)))
        }
    }
}
