public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro
public import Tagged

extension Census.Shape {
    @Coded
    @Memberwise
    public struct Report: Hashable, Sendable {
        public let shapes: [Census.Shape]
        public let unread: [Census.Repository.ID]
    }
}

extension Census.Shape.Report: JSON.Coded {}
