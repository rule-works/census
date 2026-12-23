public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Thinning {
    @Coded
    @Memberwise
    public struct Size: Hashable, Sendable {
        public let lines: Cardinal
        public let targets: Cardinal
    }
}

extension Census.Thinning.Size: JSON.Coded {}
