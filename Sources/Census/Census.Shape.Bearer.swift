public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged

extension Census.Shape {
    @Coded
    public struct Bearer: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let path: Census.Declaration.Path

        public init(repository: Census.Repository.ID, path: Census.Declaration.Path) {
            self.repository = repository
            self.path = path
        }
    }
}

extension Census.Shape.Bearer: JSON.Coded {}
