public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro
public import Tagged

extension Census.Shape {
    @Coded
    @Memberwise
    public struct Bearer: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let path: Census.Declaration.Path
    }
}

extension Census.Shape.Bearer: JSON.Coded {}
