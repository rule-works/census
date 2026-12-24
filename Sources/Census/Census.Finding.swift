public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro
public import Tagged

extension Census {
    @Coded(nulls: .omitted)
    @Memberwise
    public struct Finding: Hashable, Sendable {
        public let rule: Census.Rule
        public let package: Census.Package.ID
        public let detail: String
        public var verdict: Census.Verdict? = nil
        public var remedy: Remedy? = nil
        public var move: Census.Finding.Move? = nil
    }
}

extension Census.Finding {
    public var isJudged: Bool { verdict.map { $0.judgement != .exception } ?? false }

    public var repository: Census.Repository.ID { .init(package.underlying.split(separator: "/").prefix(2).joined(separator: "/")) }

    public var isForkCopy: Bool { rule == .bodyCopy && repository.underlying.lowercased().hasPrefix("rule-forks/") }

    static let shapeAlike = " has the same shape as "

    public var isSameShape: Bool { rule == .bodyCopy && detail.contains(Self.shapeAlike) }

    public var cycle: [Census.Package.ID] {
        guard rule == .packageCycle else { return [] }
        return detail.split(separator: " → ").dropLast().map { step in Census.Package.ID(String(step.prefix { $0 != " " })) }
    }
}

extension Census.Finding: JSON.Coded {}
