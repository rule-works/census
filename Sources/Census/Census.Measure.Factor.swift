public import Cardinal
public import JSON

extension Census.Measure {
    public struct Factor: Hashable, Sendable {
        public let thousandths: Cardinal

        public init(thousandths: Cardinal) {
            self.thousandths = thousandths
        }
    }
}

extension Census.Measure.Factor {
    public static let noise = Self(thousandths: 1_050)

    public init(before: Cardinal, after: Cardinal) {
        guard before != after else {
            self.init(thousandths: 1_000)
            return
        }
        let base = max(UInt(before), 1)
        let (product, overflow) = UInt(after).multipliedReportingOverflow(by: 1_000)
        self.init(thousandths: Cardinal(overflow ? .max : product / base))
    }
}

extension Census.Measure.Factor: Comparable {
    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.thousandths < rhs.thousandths }
}

extension Census.Measure.Factor: CustomStringConvertible {
    public var description: String {
        let hundredths = String(UInt(thousandths) % 1_000 / 10)
        return "×\(UInt(thousandths) / 1_000).\(hundredths.count < 2 ? "0" : "")\(hundredths)"
    }
}

extension Census.Measure.Factor: JSON.Coded {
    public static var coder: Coder { Coder() }
}
