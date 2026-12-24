public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census {
    @Coded
    @Memberwise
    public struct Gaps: Hashable, Sendable {
        public let gaps: [Census.Gap]
        @Default(0) public let left: Cardinal
    }
}

extension Census.Gaps {
    public static let listed: Cardinal = 50

    public init(ranking gaps: [Census.Gap], of total: Cardinal, limit: Cardinal) {
        let shown = Census.Gap.ranked(gaps).prefix(Int(clamping: limit))
        self.init(gaps: Array(shown), left: Cardinal(UInt(total) - UInt(shown.count)))
    }
}

extension Census.Gaps: JSON.Coded {}
