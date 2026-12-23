public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Lint.Sites {
    @Coded
    @Memberwise
    public struct Kept: Hashable, Sendable {
        public let tool: Census.Lint.Tool
        public let rule: String
        public let severity: Census.Lint.Severity
        public let findings: Cardinal
        public let kept: Cardinal
    }
}

extension Census.Lint.Sites.Kept: JSON.Coded {}
