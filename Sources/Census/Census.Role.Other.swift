public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged

extension Census.Role {
    @Coded
    public struct Other: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let path: Census.Declaration.Path
        public let kind: Census.Declaration.Kind

        public init(repository: Census.Repository.ID, path: Census.Declaration.Path, kind: Census.Declaration.Kind) {
            self.repository = repository
            self.path = path
            self.kind = kind
        }
    }
}

extension Census.Role.Other: JSON.Coded {}
