public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Status {
    @Coded
    @Memberwise
    public struct Platform: Hashable, Sendable {
        public let kind: Census.Check.Kind
        public let passed: Cardinal
        @Default(0) public let buildsOnly: Cardinal
        @Default(0) public let doesNotApply: Cardinal
        public let failed: Cardinal
        public let notMeasured: Cardinal
        @Default(0) public let unexcepted: Cardinal
    }
}

extension Census.Status.Platform: JSON.Coded {}
