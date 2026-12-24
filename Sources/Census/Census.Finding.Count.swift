public import Cardinal
import Product_Macro
import Tagged

extension Census.Finding {
    @Memberwise
    public struct Count: Hashable, Sendable {
        public let rule: Census.Rule
        public let findings: Cardinal
        public let packages: Cardinal
        public let details: Cardinal
    }
}

extension Census.Finding.Count {
    public init(of rule: Census.Rule, in findings: [Census.Finding]) {
        let own = findings.filter { $0.rule == rule && !$0.isSameShape }
        self.init(
            rule: rule,
            findings: Cardinal(UInt(own.count)),
            packages: Cardinal(UInt(Set(own.map(\.package)).count)),
            details: Cardinal(UInt(Set(own.map(\.detail)).count))
        )
    }
}

extension Census.Finding.Count: CustomStringConvertible {
    public var description: String {
        var text = rule.rawValue
        text.reserveCapacity(text.utf8.count + 96)
        text += ": "
        text += findings.description
        text += " findings, "
        text += packages.description
        text += " packages, "
        text += details.description
        text += " details"
        return text
    }
}
