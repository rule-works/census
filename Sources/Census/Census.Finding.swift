public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged

extension Census {
    @Coded(nulls: .omitted)
    public struct Finding: Hashable, Sendable {
        public let rule: Census.Rule
        public let package: Census.Package.ID
        public let detail: String
        public var verdict: Census.Verdict?
        public var move: Census.Finding.Move?

        public init(
            rule: Census.Rule,
            package: Census.Package.ID,
            detail: String,
            verdict: Census.Verdict? = nil,
            move: Census.Finding.Move? = nil
        ) {
            self.rule = rule
            self.package = package
            self.detail = detail
            self.verdict = verdict
            self.move = move
        }
    }
}

extension Census.Finding {
    public var isJudged: Bool { verdict.map { $0.judgement != .exception } ?? false }

    public var repository: Census.Repository.ID { .init(package.underlying.split(separator: "/").prefix(2).joined(separator: "/")) }

    public var cycle: [Census.Package.ID] {
        guard rule == .packageCycle else { return [] }
        return detail.split(separator: " → ").dropLast().map { step in Census.Package.ID(String(step.prefix { $0 != " " })) }
    }
}

extension Census.Finding: JSON.Coded {}
