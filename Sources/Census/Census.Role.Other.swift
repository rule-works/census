public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro
public import Tagged

extension Census.Role {
    @Coded
    @Memberwise
    public struct Other: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let path: Census.Declaration.Path
        public let kind: Census.Declaration.Kind
    }
}

extension Census.Role.Other: JSON.Coded {}
