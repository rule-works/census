public import JSON
import JSON_Macros
import Product_Macro

extension Census.Check {
    @Coded
    @Memberwise
    public struct Ground: Hashable, Sendable {
        public let cause: Cause
        public let name: String
    }
}

extension Census.Check.Ground: JSON.Coded {}

extension Census.Check.Ground {
    public init?(state: Census.Check.State, detail: String) {
        switch state {
        case .offplatform: self.init(cause: .platform, name: detail)
        case .empty: self.init(cause: .nothingToJudge, name: detail)
        case .green, .red, .excepted, .notbuilt, .notrun: return nil
        }
    }
}
