public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro
public import Tagged

extension Census.Mention {
    @Coded
    @Memberwise
    public struct Use: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let package: String
        public let target: String
        public let file: Git.Path
        public let lines: [Cardinal]
    }
}

extension Census.Mention.Use: JSON.Coded {}
