public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged

extension Census {
    @Coded
    public struct Finding: Hashable, Sendable {
        public let rule: Census.Rule
        public let package: Census.Package.ID
        public let detail: String

        public init(rule: Census.Rule, package: Census.Package.ID, detail: String) {
            self.rule = rule
            self.package = package
            self.detail = detail
        }
    }
}

extension Census.Finding {
    public var cycle: [Census.Package.ID] {
        guard rule == .packageCycle else { return [] }
        return detail.split(separator: " → ").dropLast().map { step in Census.Package.ID(String(step.prefix { $0 != " " })) }
    }
}

extension Census.Finding: JSON.Coded {}
