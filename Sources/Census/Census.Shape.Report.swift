public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged

extension Census.Shape {
    @Coded
    public struct Report: Hashable, Sendable {
        public let shapes: [Census.Shape]
        public let unread: [Census.Repository.ID]

        public init(shapes: [Census.Shape], unread: [Census.Repository.ID]) {
            self.shapes = shapes
            self.unread = unread
        }
    }
}

extension Census.Shape.Report: JSON.Coded {}
